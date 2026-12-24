//! lotus-share: kiểm phiên bản lúc khởi động, giống ứng dụng (`app/lib/util/update_check.dart`,
//! `docs/vi/CAP-NHAT-BAT-BUOC.md`).
//!
//! Đọc `phien-ban-v2.json` (`/phien-ban.json` chỉ dành cho bản cũ, số build nhân 10) với thời hạn ngắn; mất mạng, quá giờ hay tệp sai định dạng đều coi như "không có thông tin" và
//! KHÔNG chặn. Địa chỉ tệp và trang tải về cố định trong mã - không bao giờ lấy URL từ nội dung tệp.

use serde::Deserialize;
use std::time::Duration;

// Tên miền: nguồn DUY NHẤT là `ten-mien.json` ở gốc repo (phiếu 20261201-TMD1); test `ten_mien_khop_nguon` chặn lệch.
macro_rules! trang_san_pham {
    () => {
        "https://lotus.tsumind.com"
    };
}
/// Host cũ: dự phòng đọc `phien-ban-v2.json` tới TM11.
macro_rules! trang_san_pham_cu {
    () => {
        "https://lotus.tsudev.com" // TMNC-EXCEPTION: dự phòng tới TM11
    };
}

/// Thử lần lượt: host mới trước, lỗi thì host cũ.
pub const MANIFEST_URLS: [&str; 2] = [
    concat!(trang_san_pham!(), "/phien-ban-v2.json"),
    concat!(trang_san_pham_cu!(), "/phien-ban-v2.json"),
];
pub const DOWNLOAD_URL: &str = concat!(trang_san_pham!(), "/tai-ve/");
const TIMEOUT: Duration = Duration::from_secs(3);
/// Tệp phiên bản chỉ vài chục byte; đọc tối đa ngần này để máy chủ lạ không làm đầy bộ nhớ.
const MAX_BODY: usize = 16 * 1024;

/// Số build của CLI (= số sau dấu `+` trong `app/pubspec.yaml`, do `build.rs` đọc).
pub fn current_build() -> Option<u64> {
    option_env!("LOTUS_SHARE_BUILD").and_then(|b| b.parse().ok())
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Manifest {
    pub latest_version: String,
    pub latest_build: u64,
    pub minimum_build: u64,
    /// `ganDay` (tuỳ chọn): build các bản gần đây, giảm dần, `[0]` == `latest_build`, tối đa 10 - đếm số bản chậm cho nhãn
    /// huy hiệu (APP_INTEGRITY.md 2.6). Sai khuôn ⇒ `None` (không bỏ cả tệp).
    pub recent_builds: Option<Vec<u64>>,
}

#[derive(Deserialize)]
struct RawManifest {
    schema: u32,
    #[serde(rename = "phienBan")]
    version: String,
    #[serde(rename = "moiNhat")]
    latest: u64,
    #[serde(rename = "toiThieu")]
    minimum: u64,
    /// Đọc thô để kiểu sai của trường tuỳ chọn không làm hỏng cả tệp (bản cũ của ứng dụng cũng bỏ qua trường này).
    #[serde(rename = "ganDay", default)]
    recent: Option<serde_json::Value>,
}

fn parse_recent(raw: Option<&serde_json::Value>, latest: u64) -> Option<Vec<u64>> {
    let items = raw?.as_array()?;
    if items.is_empty() || items.len() > 10 {
        return None;
    }
    let builds: Vec<u64> = items
        .iter()
        .map(serde_json::Value::as_u64)
        .collect::<Option<_>>()?;
    let ok = builds[0] == latest
        && builds.iter().all(|&b| b >= 1)
        && builds.windows(2).all(|w| w[1] < w[0]);
    ok.then_some(builds)
}

impl Manifest {
    /// Đọc và kiểm chặt như ứng dụng; sai định dạng trả `None` (không chặn ai).
    pub fn parse(body: &str) -> Option<Self> {
        let raw: RawManifest = serde_json::from_str(body).ok()?;
        let version_ok = {
            let parts: Vec<&str> = raw.version.split('.').collect();
            parts.len() == 3
                && parts
                    .iter()
                    .all(|p| !p.is_empty() && p.bytes().all(|b| b.is_ascii_digit()))
        };
        if raw.schema != 1 || !version_ok || raw.minimum < 1 || raw.latest < raw.minimum {
            return None;
        }
        Some(Self {
            recent_builds: parse_recent(raw.recent.as_ref(), raw.latest),
            latest_version: raw.version,
            latest_build: raw.latest,
            minimum_build: raw.minimum,
        })
    }
}

#[derive(Debug, PartialEq, Eq)]
pub enum Decision {
    UpToDate,
    Optional,
    Required,
}

/// Nhãn trợ năng của huy hiệu "bản cũ" (APP_INTEGRITY.md 2.6): CLI không có biểu tượng nên in nhãn ở đầu dòng nhắc.
/// `k` = số bản trong `ganDay` mới hơn bản đang chạy; thiếu `ganDay` mà đang cũ ⇒ `k` = 1.
pub fn badge_label(current: Option<u64>, manifest: Option<&Manifest>) -> Option<&'static str> {
    let (cur, m) = (current?, manifest?);
    let k = match &m.recent_builds {
        Some(recent) => recent.iter().filter(|&&b| b > cur).count(),
        None => usize::from(cur < m.latest_build),
    };
    match k {
        0 => None,
        1 => Some("Có phiên bản mới - cần cập nhật"),
        _ => Some("Đã cũ nhiều phiên bản - cần cập nhật ngay"),
    }
}

/// Số build không đọc được (bản tự build ngoài cây mã) thì không chặn.
pub fn decide(current: Option<u64>, manifest: Option<&Manifest>) -> Decision {
    match (current, manifest) {
        (Some(cur), Some(m)) if cur < m.minimum_build => Decision::Required,
        (Some(cur), Some(m)) if cur < m.latest_build => Decision::Optional,
        _ => Decision::UpToDate,
    }
}

pub async fn fetch() -> Option<Manifest> {
    for url in MANIFEST_URLS {
        if let Some(m) = fetch_from(url).await {
            return Some(m);
        }
    }
    None
}

async fn fetch_from(url: &str) -> Option<Manifest> {
    let _ = rustls::crypto::aws_lc_rs::default_provider().install_default();
    let client = reqwest::Client::builder()
        .timeout(TIMEOUT)
        .connect_timeout(TIMEOUT)
        .redirect(reqwest::redirect::Policy::none())
        .user_agent(concat!("lotus-share-cli/", env!("LOTUS_SHARE_VERSION")))
        .build()
        .ok()?;
    let response = client.get(url).send().await.ok()?;
    if !response.status().is_success() {
        return None;
    }
    let body = response.bytes().await.ok()?;
    if body.len() > MAX_BODY {
        return None;
    }
    Manifest::parse(std::str::from_utf8(&body).ok()?)
}

/// Gọi lúc khởi động. Trả `Err` khi bản này thấp hơn mức tối thiểu (main thoát với mã khác 0).
pub async fn check() -> anyhow::Result<()> {
    let manifest = fetch().await;
    let label = badge_label(current_build(), manifest.as_ref()).unwrap_or_default();
    match decide(current_build(), manifest.as_ref()) {
        Decision::UpToDate => Ok(()),
        Decision::Optional => {
            let m = manifest.expect("Optional chỉ có khi đọc được tệp phiên bản");
            eprintln!(
                "{label}: đã có Lotus Share {} (bạn đang dùng {}). Cập nhật: lotus-share-cli update (hoặc tải: {DOWNLOAD_URL})",
                m.latest_version,
                env!("LOTUS_SHARE_VERSION")
            );
            Ok(())
        }
        Decision::Required => {
            let m = manifest.expect("Required chỉ có khi đọc được tệp phiên bản");
            anyhow::bail!(
                "{label}. Bản {} không còn được hỗ trợ: cần cập nhật lên Lotus Share {} để tiếp tục.\n\
                 Cập nhật: lotus-share-cli update (hoặc tải: {DOWNLOAD_URL})\n\
                 (Bỏ qua kiểm tra: --khong-kiem-cap-nhat hoặc LOTUS_SHARE_KHONG_KIEM_CAP_NHAT=1)",
                env!("LOTUS_SHARE_VERSION"),
                m.latest_version
            )
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const OK: &str = r#"{"schema":1,"phienBan":"26.11.1801","moiNhat":26111801,"toiThieu":65}"#;

    fn manifest(latest: u64, minimum: u64) -> Manifest {
        Manifest {
            latest_version: "26.11.1801".into(),
            latest_build: latest,
            minimum_build: minimum,
            recent_builds: None,
        }
    }

    #[test]
    fn badge_label_counts_releases_behind() {
        let with = |recent: &str| {
            Manifest::parse(&format!(
                r#"{{"schema":1,"phienBan":"26.12.1501","moiNhat":26121501,"toiThieu":65,"ganDay":{recent}}}"#
            ))
            .unwrap()
        };
        let m = with("[26121501, 26120101, 26112501]");
        assert_eq!(badge_label(Some(26121501), Some(&m)), None);
        assert_eq!(
            badge_label(Some(26120101), Some(&m)),
            Some("Có phiên bản mới - cần cập nhật")
        );
        assert_eq!(
            badge_label(Some(26112501), Some(&m)),
            Some("Đã cũ nhiều phiên bản - cần cập nhật ngay")
        );
        // Thiếu hoặc sai ganDay ⇒ vàng, tệp vẫn đọc được.
        for bad in [
            "[]",
            "[26120101]",
            "[26121501, 26121501]",
            "[26121501, 26130101]",
            "\"x\"",
            "[26121501, -1]",
        ] {
            let m = with(bad);
            assert_eq!(m.recent_builds, None, "{bad}");
            assert_eq!(
                badge_label(Some(1), Some(&m)),
                Some("Có phiên bản mới - cần cập nhật"),
                "{bad}"
            );
        }
        assert_eq!(badge_label(None, Some(&m)), None);
        assert_eq!(badge_label(Some(1), None), None);
    }

    #[test]
    fn parses_the_published_shape() {
        assert_eq!(Manifest::parse(OK), Some(manifest(26111801, 65)));
        // Tệp đang phát hành ở website phải luôn đọc được.
        let published = include_str!("../../website/public/phien-ban-v2.json");
        assert!(Manifest::parse(published).is_some());
    }

    #[test]
    fn rejects_malformed_manifests() {
        for body in [
            "",
            "not json",
            r#"{"schema":2,"phienBan":"1.0.0","moiNhat":2,"toiThieu":1}"#,
            r#"{"schema":1,"phienBan":"1.0","moiNhat":2,"toiThieu":1}"#,
            r#"{"schema":1,"phienBan":"1.0.x","moiNhat":2,"toiThieu":1}"#,
            r#"{"schema":1,"phienBan":"1.0.0","moiNhat":1,"toiThieu":2}"#,
            r#"{"schema":1,"phienBan":"1.0.0","moiNhat":2,"toiThieu":0}"#,
            r#"{"schema":1,"phienBan":"1.0.0","moiNhat":-1,"toiThieu":1}"#,
            r#"{"schema":1,"phienBan":"1.0.0","moiNhat":"2","toiThieu":1}"#,
        ] {
            assert_eq!(Manifest::parse(body), None, "{body}");
        }
    }

    #[test]
    fn decides_like_the_app() {
        let m = manifest(100, 50);
        assert_eq!(decide(Some(49), Some(&m)), Decision::Required);
        assert_eq!(decide(Some(50), Some(&m)), Decision::Optional);
        assert_eq!(decide(Some(99), Some(&m)), Decision::Optional);
        assert_eq!(decide(Some(100), Some(&m)), Decision::UpToDate);
        assert_eq!(decide(Some(101), Some(&m)), Decision::UpToDate);
        // Không có thông tin (mất mạng) hoặc bản tự build: không chặn.
        assert_eq!(decide(Some(1), None), Decision::UpToDate);
        assert_eq!(decide(None, Some(&m)), Decision::UpToDate);
    }

    #[test]
    fn ten_mien_khop_nguon() {
        let v: serde_json::Value =
            serde_json::from_str(include_str!("../../ten-mien.json")).unwrap();
        assert_eq!(trang_san_pham!(), v["trangSanPham"].as_str().unwrap());
        assert_eq!(trang_san_pham_cu!(), v["trangSanPhamCu"].as_str().unwrap());
        assert!(MANIFEST_URLS[0].starts_with(trang_san_pham!()));
    }

    #[test]
    fn build_number_comes_from_pubspec() {
        let pubspec = include_str!("../../app/pubspec.yaml");
        let line = pubspec
            .lines()
            .find(|l| l.starts_with("version: "))
            .unwrap();
        let build: u64 = line.rsplit('+').next().unwrap().trim().parse().unwrap();
        assert_eq!(current_build(), Some(build));
        assert_eq!(
            env!("LOTUS_SHARE_VERSION"),
            line["version: ".len()..].split('+').next().unwrap().trim()
        );
    }
}
