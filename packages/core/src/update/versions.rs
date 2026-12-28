//! Bản kê phiên bản chung có chữ ký của hệ TsuMIND (`APP_INTEGRITY.md` 2.1, 2.1.1, 2.6; ADR-0004 mục 2.2).
//!
//! Bản kê chỉ trả lời "kênh này đã có bản mới hơn chưa, chậm mấy bản". Tệp nào được cài do mô tả gói ký bằng khoá khác quyết
//! định ([`super::verify_descriptor`]).
//!
//! Hai bước tách nhau để giao diện khoá được ngay từ bản đệm mà không chờ mạng:
//! - [`evaluate`]: kiểm lại bản kê đã đệm (chữ ký + hạn) rồi so với bản đang chạy. Không mạng.
//! - [`refresh`]: tải bản mới, kiểm, từ chối bản ký TRƯỚC bản đã đệm (chống phát lại). Trả cặp cần lưu.
//!
//! Mọi lỗi (mạng, chữ ký, hết hạn, mục sản phẩm lạ) đều là "không biết" ⇒ không khoá ai.

use super::keys::{self, PinnedKey};
use super::{
    client_builder, get_small, verify_signature, UpdateError, Version, MAX_SIGNATURE_BYTES, PRODUCT,
};
use serde::Deserialize;
use serde_json::{Map, Value};
use std::time::Duration;

/// Đường vĩnh viễn của bản kê; chữ ký = đường này + `.sig`. TMNC-EXCEPTION: XD-0062, app đã cài gọi cứng `/.well-known/tsudev/`.
pub const MANIFEST_URL: &str = "https://tsumind.com/.well-known/tsudev/versions.json"; // TMNC-EXCEPTION: XD-0062
/// Bản kê lớn nhất được nhận (25/12/2026: 4 KB cho 12 sản phẩm).
pub const MAX_MANIFEST_BYTES: usize = 128 * 1024;
/// `expires_at - issued_at` lớn nhất.
const MAX_WINDOW_SECS: i64 = 7 * 24 * 60 * 60;
/// Thời hạn cho mỗi lượt GET, kể cả kết nối (`APP_INTEGRITY.md` 2.2).
const TIMEOUT: Duration = Duration::from_secs(5);
/// Số mục `recent` tối đa được đếm.
const MAX_RECENT: usize = 10;
/// Kênh App Store: có bản mới chỉ nhắc, dưới `min` mới khoá (`APP_INTEGRITY.md` 2.2.2).
const APP_STORE: &str = "appstore";

/// Bản kê + chữ ký đúng từng byte đã nhận. Ai giữ cặp này cũng phải coi là CHƯA kiểm: [`evaluate`] kiểm lại mỗi lần đọc.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SignedManifest {
    /// `versions.json`.
    pub body: String,
    /// `versions.json.sig`.
    pub sig: String,
}

/// Kết luận cho bản đang chạy.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Status {
    /// Phiên bản mới nhất của kênh (đúng cú pháp [`Version`]).
    pub latest: String,
    /// Số bản phát hành mới hơn bản đang chạy; `0` = đang là bản mới nhất. Bản kê thiếu `recent` mà đang cũ ⇒ `1`.
    pub behind: u32,
    /// Bản đang chạy phải khoá. Mọi kênh: khi có bản mới; riêng `appstore`: khi thấp hơn `min` của kênh.
    pub must_update: bool,
}

#[derive(Deserialize)]
struct Envelope {
    v: u32,
    issued_at: i64,
    expires_at: i64,
    /// Đọc lỏng: mục lạ của sản phẩm khác không được làm hỏng cả bản kê.
    products: Map<String, Value>,
}

/// Chữ ký đứng vững rồi mới đọc JSON. KHÔNG xét hạn: bản đệm hết hạn vẫn cho biết `issued_at` để chống phát lại.
fn open(m: &SignedManifest, keys: &[PinnedKey]) -> Option<Envelope> {
    if m.body.len() > MAX_MANIFEST_BYTES || m.sig.len() > MAX_SIGNATURE_BYTES {
        return None;
    }
    verify_signature(m.body.as_bytes(), m.sig.as_bytes(), keys).ok()?;
    let e: Envelope = serde_json::from_str(&m.body).ok()?;
    let window = e.expires_at.checked_sub(e.issued_at)?;
    (e.v == 1 && (1..=MAX_WINDOW_SECS).contains(&window)).then_some(e)
}

fn status(e: &Envelope, channel: &str, platform: &str, current: &str) -> Option<Status> {
    let current = Version::parse(current)?;
    let app_store = channel == APP_STORE;
    let channel = e.products.get(PRODUCT)?.get("channels")?.get(channel)?;
    // Có mục nền tảng thì chỉ đọc mục đó: `latest` cấp kênh có thể thuộc nền tảng khác (2.1.1).
    let entry = match channel.get("platforms").and_then(|p| p.get(platform)) {
        Some(p) => p,
        None => channel,
    };
    let latest = entry.get("latest")?.as_str()?;
    let newest = Version::parse(latest)?;
    let behind = if newest <= current {
        0
    } else {
        let mut newer: Vec<Version> = entry
            .get("recent")
            .and_then(Value::as_array)
            .into_iter()
            .flatten()
            .take(MAX_RECENT)
            .filter_map(|v| Version::parse(v.as_str()?))
            .filter(|v| *v > current && *v <= newest)
            .collect();
        newer.sort_unstable();
        newer.dedup();
        u32::try_from(newer.len()).unwrap_or(u32::MAX).max(1)
    };
    let must_update = if app_store {
        // `min` cao hơn `latest` là khai nhầm: khoá thì người dùng không có bản nào để lên.
        entry
            .get("min")
            .and_then(Value::as_str)
            .and_then(Version::parse)
            .is_some_and(|min| min <= newest && current < min)
    } else {
        newest > current
    };
    Some(Status {
        latest: latest.to_owned(),
        behind,
        must_update,
    })
}

fn now() -> i64 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .ok()
        .and_then(|d| i64::try_from(d.as_secs()).ok())
        // Đồng hồ trước 1970: coi mọi bản kê là hết hạn.
        .unwrap_or(i64::MAX)
}

/// So bản đang chạy với bản kê đã lưu. `None` = không biết (chữ ký sai, hết hạn, không có mục của kênh) ⇒ không khoá.
#[must_use]
pub fn evaluate(
    m: &SignedManifest,
    channel: &str,
    platform: &str,
    current: &str,
) -> Option<Status> {
    evaluate_with(m, keys::VERSIONS, now(), channel, platform, current)
}

fn evaluate_with(
    m: &SignedManifest,
    keys: &[PinnedKey],
    now: i64,
    channel: &str,
    platform: &str,
    current: &str,
) -> Option<Status> {
    let e = open(m, keys)?;
    (now < e.expires_at)
        .then(|| status(&e, channel, platform, current))
        .flatten()
}

/// Bản vừa tải được nhận khi: chữ ký đúng, còn hạn, không ký trước bản đã đệm.
fn accept(
    fresh: SignedManifest,
    cached: Option<&SignedManifest>,
    keys: &[PinnedKey],
    now: i64,
) -> Option<SignedManifest> {
    let e = open(&fresh, keys)?;
    let floor = cached.and_then(|c| open(c, keys)).map(|c| c.issued_at);
    (now < e.expires_at && floor.is_none_or(|f| e.issued_at >= f)).then_some(fresh)
}

/// Tải bản kê mới. `None` = giữ bản đã đệm (mất mạng, sai chữ ký, bị phát lại bản cũ).
pub async fn refresh(cached: Option<&SignedManifest>) -> Option<SignedManifest> {
    refresh_with(MANIFEST_URL, true, keys::VERSIONS, now(), cached).await
}

async fn refresh_with(
    url: &str,
    https_only: bool,
    keys: &[PinnedKey],
    now: i64,
    cached: Option<&SignedManifest>,
) -> Option<SignedManifest> {
    match download(url, https_only).await {
        Ok(fresh) => {
            let accepted = accept(fresh, cached, keys, now);
            if accepted.is_none() {
                tracing::warn!(
                    "Bản kê phiên bản không được nhận (chữ ký, hạn hoặc cũ hơn bản đệm)"
                );
            }
            accepted
        }
        Err(e) => {
            tracing::info!("Không tải được bản kê phiên bản: {e}");
            None
        }
    }
}

async fn download(url: &str, https_only: bool) -> Result<SignedManifest, UpdateError> {
    let client = client_builder(https_only)
        // Chuẩn 2.1: chuyển hướng là lỗi.
        .redirect(reqwest::redirect::Policy::none())
        .timeout(TIMEOUT)
        .build()
        .map_err(|_| UpdateError::Network)?;
    let sig_url = format!("{url}.sig");
    let (body, sig) = tokio::try_join!(
        get_small(&client, url, MAX_MANIFEST_BYTES),
        get_small(&client, &sig_url, MAX_SIGNATURE_BYTES),
    )?;
    let text = |b| String::from_utf8(b).map_err(|_| UpdateError::BadSignature);
    Ok(SignedManifest {
        body: text(body)?,
        sig: text(sig)?,
    })
}

#[cfg(test)]
#[path = "versions_tests.rs"]
mod tests;
