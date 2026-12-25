//! Cập nhật một chạm - tải + kiểm gói (ADR-0004 mục 2.3; `APP_INTEGRITY.md` 2.7, 2.7.1).
//!
//! Nguồn `latest` (ứng dụng: bản kê chung có chữ ký, [`versions`]; CLI: `phien-ban-v2.json`) chỉ nói **khi nào** có bản mới. Mô-đun này quyết **tệp
//! nào** được giao cho trình cài, theo thứ tự - sai bước nào dừng ngay và xoá tệp tạm:
//!
//! 1. `latest` đúng cú pháp `YY.M.DDNN` và lớn hơn bản đang chạy; URL dựng từ hằng [`RELEASE_BASE`] + `latest` (không bao
//!    giờ lấy URL từ dữ liệu tải về).
//! 2. Mô tả gói `lotus-share_<V>_update-<nền tảng>-<kiến trúc>.json` (≤ 4 KiB) + `.sig` (≤ 1 KiB, JWS tách) ký bằng khoá
//!    ghim [`keys::UPDATER`] ⇒ lược đồ chặt ⇒ đúng sản phẩm/nền tảng/kiến trúc ⇒ `version` = `latest` ⇒ `asset` đúng tên
//!    chuẩn ⇒ `size` trong trần.
//! 3. Tải `asset` (chỉ HTTPS, chỉ chuyển hướng trong [`ALLOWED_HOSTS`], dừng khi vượt `size`, huỷ được giữa chừng) vào
//!    `<asset>.part` ⇒ cỡ + SHA-256 trùng ⇒ đổi tên thành `<asset>` ⇒ mở lại chỉ cho chia sẻ đọc và băm lần nữa trên
//!    đúng handle sẽ giữ tới khi giao trình cài ([`VerifiedPackage`], chống tráo tệp giữa lúc kiểm và lúc cài).
//!
//! Mạng chỉ E2 (ADR-0008 bộ quy ước; ADR-0004 mục 2.8): GET, User-Agent chung, không cookie, không định danh.

pub mod keys;
pub mod versions;

use crate::util::base64;
use ed25519_dalek::{Signature, VerifyingKey};
use keys::PinnedKey;
use serde::Deserialize;
use sha2::{Digest, Sha256};
use std::fs::File;
use std::io::Read;
use std::io::Write;
use std::path::{Path, PathBuf};
use std::time::Duration;
use tokio_util::sync::CancellationToken;

/// Tên sản phẩm trong mô tả gói và tiền tố tên tệp.
pub const PRODUCT: &str = "lotus-share";
/// Thư mục tải của mọi bản phát hành (`/v<V>/<tệp>` nối sau). Không hiển thị cho người dùng (PRODUCT_POLICY 3.10).
// GHLINK-MAY: updater tải mô tả gói ký + tệp cài từ Release (lớp máy, ADR-0004)
pub const RELEASE_BASE: &str = "https://github.com/tsumind-org/lotus-share/releases/download";
/// Host được phép trên đường tải (GitHub chuyển hướng tệp Release sang host lưu trữ của mình).
pub const ALLOWED_HOSTS: &[&str] = &["github.com", "release-assets.githubusercontent.com"];
/// Chữ ký mô tả gói lớn nhất được nhận.
pub const MAX_SIGNATURE_BYTES: usize = 1024;
/// Mô tả gói lớn nhất được nhận.
pub const MAX_DESCRIPTOR_BYTES: usize = 4 * 1024;
/// Gói lớn nhất được nhận (mô tả khai lớn hơn ⇒ bỏ).
pub const MAX_PACKAGE_BYTES: u64 = 512 * 1024 * 1024;
/// Thời hạn kết nối (ADR-0004 mục 2.8).
pub const CONNECT_TIMEOUT: Duration = Duration::from_secs(10);
/// Thời hạn chờ mỗi lượt đọc - không phải cả lượt tải: gói lớn trên mạng chậm vẫn tải xong.
pub const READ_TIMEOUT: Duration = Duration::from_secs(30);
/// Thuật toán duy nhất được nhận ở header JWS.
const ALG: &str = "EdDSA";

/// Gói cài đặt của một nền tảng + kiến trúc (ADR-0004 mục 2.3). Ứng dụng giao diện Linux/macOS: chưa (mục 4).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Target {
    /// Bộ cài Inno Windows x64.
    WindowsX64,
    /// Bộ cài Inno Windows ARM64.
    WindowsArm64,
    /// APK Android `arm64-v8a`.
    AndroidArm64,
    /// APK Android `armeabi-v7a`.
    AndroidArmv7,
    /// APK Android `x86_64`.
    AndroidX64,
    /// `lotus-share-cli` Windows x64.
    CliWindowsX64,
    /// `lotus-share-cli` Windows ARM64.
    CliWindowsArm64,
    /// `lotus-share-cli` Linux x64.
    CliLinuxX64,
    /// `lotus-share-cli` Linux ARM64.
    CliLinuxArm64,
}

impl Target {
    /// Mọi đích có mô tả gói (thứ tự cố định - workflow phát hành ký đúng các đích này).
    pub const ALL: [Self; 9] = [
        Self::WindowsX64,
        Self::WindowsArm64,
        Self::AndroidArm64,
        Self::AndroidArmv7,
        Self::AndroidX64,
        Self::CliWindowsX64,
        Self::CliWindowsArm64,
        Self::CliLinuxX64,
        Self::CliLinuxArm64,
    ];

    /// Trường `platform` của mô tả gói (CLI là sản phẩm riêng trong cùng Release nên mang tiền tố `cli-`).
    #[must_use]
    pub const fn platform(self) -> &'static str {
        match self {
            Self::WindowsX64 | Self::WindowsArm64 => "windows",
            Self::AndroidArm64 | Self::AndroidArmv7 | Self::AndroidX64 => "android",
            Self::CliWindowsX64 | Self::CliWindowsArm64 => "cli-windows",
            Self::CliLinuxX64 | Self::CliLinuxArm64 => "cli-linux",
        }
    }

    /// Trường `arch` của mô tả gói.
    #[must_use]
    pub const fn arch(self) -> &'static str {
        match self {
            Self::WindowsX64 | Self::AndroidX64 | Self::CliWindowsX64 | Self::CliLinuxX64 => "x64",
            Self::WindowsArm64
            | Self::AndroidArm64
            | Self::CliWindowsArm64
            | Self::CliLinuxArm64 => "arm64",
            Self::AndroidArmv7 => "armv7",
        }
    }

    /// Đích theo cặp (`platform`, `arch`) - dùng ở cầu nối Dart và CLI.
    #[must_use]
    pub fn from_parts(platform: &str, arch: &str) -> Option<Self> {
        Self::ALL
            .into_iter()
            .find(|t| t.platform() == platform && t.arch() == arch)
    }

    /// Đích của chính `lotus-share-cli` đang chạy (theo cấu hình dựng); nền tảng không có gói CLI ⇒ `None`.
    #[must_use]
    pub const fn current_cli() -> Option<Self> {
        if cfg!(all(windows, target_arch = "x86_64")) {
            Some(Self::CliWindowsX64)
        } else if cfg!(all(windows, target_arch = "aarch64")) {
            Some(Self::CliWindowsArm64)
        } else if cfg!(all(target_os = "linux", target_arch = "x86_64")) {
            Some(Self::CliLinuxX64)
        } else if cfg!(all(target_os = "linux", target_arch = "aarch64")) {
            Some(Self::CliLinuxArm64)
        } else {
            None
        }
    }

    /// Tên tệp gói chuẩn của phiên bản `v` - khớp bước đặt tên trong `.github/workflows/release-lotus.yml`.
    #[must_use]
    pub fn asset_name(self, v: &str) -> String {
        let a = self.arch();
        match self {
            Self::WindowsX64 | Self::WindowsArm64 => format!("{PRODUCT}_{v}_windows-{a}-setup.exe"),
            Self::AndroidArm64 | Self::AndroidArmv7 | Self::AndroidX64 => {
                format!("{PRODUCT}_{v}_android-{a}.apk")
            }
            Self::CliWindowsX64 | Self::CliWindowsArm64 => {
                format!("{PRODUCT}-cli_{v}_windows-{a}.exe")
            }
            Self::CliLinuxX64 | Self::CliLinuxArm64 => format!("{PRODUCT}-cli_{v}_linux-{a}"),
        }
    }

    /// Tên tệp mô tả gói (chữ ký = tên này + `.sig`).
    #[must_use]
    pub fn descriptor_name(self, v: &str) -> String {
        format!(
            "{PRODUCT}_{v}_update-{}-{}.json",
            self.platform(),
            self.arch()
        )
    }
}

/// Phiên bản `YY.M.DDNN` (`VERSIONING.md` mục 2), so theo số từng phần - không bao giờ so chuỗi.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub struct Version([u32; 3]);

impl Version {
    /// Phân tích chặt `^[0-9]{2}\.[0-9]{1,2}\.[0-9]{4}$` (chỉ chữ số ASCII). Chuỗi này đi vào URL và tên tệp.
    #[must_use]
    pub fn parse(s: &str) -> Option<Self> {
        let mut parts = s.split('.');
        let (Some(a), Some(b), Some(c), None) =
            (parts.next(), parts.next(), parts.next(), parts.next())
        else {
            return None;
        };
        let digits = |p: &str, min: usize, max: usize| {
            (min..=max).contains(&p.len()) && p.bytes().all(|b| b.is_ascii_digit())
        };
        if !(digits(a, 2, 2) && digits(b, 1, 2) && digits(c, 4, 4)) {
            return None;
        }
        Some(Self([a.parse().ok()?, b.parse().ok()?, c.parse().ok()?]))
    }
}

/// Lý do dừng. Mọi lý do đều giữ bản đang chạy nguyên vẹn; giao diện hiện một câu + **Thử lại** + **Tải thủ công**.
#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum UpdateError {
    /// `latest` sai cú pháp hoặc không lớn hơn bản đang chạy.
    #[error("phiên bản không hợp lệ hoặc không mới hơn")]
    NotNewer,
    /// Lỗi mạng, mã HTTP khác 200, chuyển hướng ra ngoài danh sách host.
    #[error("lỗi mạng")]
    Network,
    /// Chữ ký/mô tả/gói vượt trần cỡ.
    #[error("tệp quá lớn")]
    TooLarge,
    /// Chữ ký mô tả gói sai, thiếu, thuật toán khác, hoặc `kid` chưa ghim (kể cả khi không ghim khoá nào).
    #[error("chữ ký gói không hợp lệ")]
    BadSignature,
    /// Mô tả gói đúng chữ ký nhưng không dành cho bản này (lược đồ, sản phẩm, nền tảng, phiên bản, tên tệp).
    #[error("mô tả gói không khớp")]
    Mismatch,
    /// Cỡ hoặc SHA-256 của tệp đã tải khác mô tả.
    #[error("SHA-256 không khớp")]
    HashMismatch,
    /// Người dùng bấm **Huỷ**.
    #[error("đã huỷ")]
    Cancelled,
    /// Không ghi/đọc được tệp tạm (hết chỗ, tệp bị khoá).
    #[error("lỗi ghi tệp")]
    Io,
}

/// Mô tả gói đã kiểm.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Package {
    /// Phiên bản trong gói (= `latest`, lớn hơn bản đang chạy).
    pub version: String,
    /// Tên tệp gói.
    pub asset: String,
    /// Số byte chính xác của gói.
    pub size: u64,
    /// SHA-256 của gói (hex thường).
    pub sha256: String,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Descriptor {
    v: u32,
    product: String,
    platform: String,
    arch: String,
    version: String,
    asset: String,
    size: u64,
    sha256: String,
}

#[derive(Deserialize)]
struct Header {
    alg: Option<String>,
    kid: Option<String>,
    crit: Option<serde_json::Value>,
}

/// Kiểm JWS tách `<b64url(header)>..<b64url(chữ ký)>` phủ `b64url(header) + "." + b64url(body)` bằng `verify_strict`.
fn verify_signature(body: &[u8], sig: &[u8], keys: &[PinnedKey]) -> Result<(), UpdateError> {
    let text = std::str::from_utf8(sig).map_err(|_| UpdateError::BadSignature)?;
    // Dòng mới ở cuối là độ lỏng duy nhất cho phép.
    let text = text.trim_end_matches(['\n', '\r']);
    let mut parts = text.split('.');
    let (Some(header_b64), Some(""), Some(sig_b64), None) =
        (parts.next(), parts.next(), parts.next(), parts.next())
    else {
        return Err(UpdateError::BadSignature);
    };
    let header: Header =
        serde_json::from_slice(&base64::decode(header_b64).map_err(|_| UpdateError::BadSignature)?)
            .map_err(|_| UpdateError::BadSignature)?;
    if header.alg.as_deref() != Some(ALG) || header.crit.is_some() {
        return Err(UpdateError::BadSignature);
    }
    let key = header
        .kid
        .as_deref()
        .and_then(|kid| keys::find(keys, kid))
        .ok_or(UpdateError::BadSignature)?;
    let key = VerifyingKey::from_bytes(key).map_err(|_| UpdateError::BadSignature)?;
    let raw: [u8; 64] = base64::decode(sig_b64)
        .map_err(|_| UpdateError::BadSignature)?
        .try_into()
        .map_err(|_| UpdateError::BadSignature)?;
    // Đoạn header đúng như đã nhận, không mã hoá lại.
    let input = format!("{header_b64}.{}", base64::encode(body));
    key.verify_strict(input.as_bytes(), &Signature::from_bytes(&raw))
        .map_err(|_| UpdateError::BadSignature)
}

/// Kiểm cú pháp `latest` và so với bản đang chạy; trả chuỗi phiên bản dùng trong URL.
fn checked_latest(latest: &str, current: &str) -> Result<String, UpdateError> {
    match (Version::parse(latest), Version::parse(current)) {
        (Some(l), Some(c)) if l > c => Ok(latest.to_owned()),
        _ => Err(UpdateError::NotNewer),
    }
}

/// URL của mô tả gói, chữ ký và gói cho `latest` (phải đã qua [`Version::parse`]).
#[must_use]
pub fn urls(base: &str, target: Target, latest: &str) -> (String, String, String) {
    let dir = format!("{base}/v{latest}");
    let d = target.descriptor_name(latest);
    (
        format!("{dir}/{d}"),
        format!("{dir}/{d}.sig"),
        format!("{dir}/{}", target.asset_name(latest)),
    )
}

/// Kiểm mô tả gói (bước 1-2) bằng khoá ghim [`keys::UPDATER`] - không có đường công khai nào truyền khoá khác.
pub fn verify_descriptor(
    body: &[u8],
    sig: &[u8],
    target: Target,
    latest: &str,
    current: &str,
) -> Result<Package, UpdateError> {
    verify_descriptor_with(body, sig, keys::UPDATER, target, latest, current)
}

/// Như [`verify_descriptor`] với khoá cho trước (test). Chữ ký đứng vững rồi mới đọc JSON.
pub(crate) fn verify_descriptor_with(
    body: &[u8],
    sig: &[u8],
    keys: &[PinnedKey],
    target: Target,
    latest: &str,
    current: &str,
) -> Result<Package, UpdateError> {
    let latest = checked_latest(latest, current)?;
    if sig.len() > MAX_SIGNATURE_BYTES || body.len() > MAX_DESCRIPTOR_BYTES {
        return Err(UpdateError::TooLarge);
    }
    verify_signature(body, sig, keys)?;
    let d: Descriptor = serde_json::from_slice(body).map_err(|_| UpdateError::Mismatch)?;
    let sha_ok = d.sha256.len() == 64
        && d.sha256
            .bytes()
            .all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b));
    if d.v != 1
        || d.product != PRODUCT
        || d.platform != target.platform()
        || d.arch != target.arch()
        || d.version != latest
        || d.asset != target.asset_name(&latest)
        || !sha_ok
        || d.size == 0
    {
        return Err(UpdateError::Mismatch);
    }
    if d.size > MAX_PACKAGE_BYTES {
        return Err(UpdateError::TooLarge);
    }
    Ok(Package {
        version: d.version,
        asset: d.asset,
        size: d.size,
        sha256: d.sha256,
    })
}

/// Gói đã kiểm, kèm handle mở chỉ cho chia sẻ đọc (Windows: tiến trình khác không ghi/xoá/đổi tên được tệp tới khi handle
/// đóng). Giữ giá trị này tới lúc giao trình cài rồi mới thả.
#[derive(Debug)]
pub struct VerifiedPackage {
    /// Đường dẫn gói trong thư mục đệm.
    pub path: PathBuf,
    /// Mô tả gói đã kiểm.
    pub package: Package,
    /// Handle đã băm - đừng đóng trước khi trình cài đã nhận tệp.
    pub file: File,
}

fn open_shared_read(path: &Path) -> std::io::Result<File> {
    let mut o = std::fs::OpenOptions::new();
    o.read(true);
    #[cfg(windows)]
    {
        use std::os::windows::fs::OpenOptionsExt;
        // FILE_SHARE_READ: cấm ghi, xoá, đổi tên khi handle còn mở.
        o.share_mode(0x0000_0001);
    }
    o.open(path)
}

fn hash_reader(mut r: impl Read) -> std::io::Result<(u64, String)> {
    let mut h = Sha256::new();
    let mut buf = vec![0u8; 64 * 1024];
    let mut n: u64 = 0;
    loop {
        let k = r.read(&mut buf)?;
        if k == 0 {
            break;
        }
        h.update(&buf[..k]);
        n += k as u64;
    }
    Ok((n, crate::crypto::hash::to_hex(&h.finalize())))
}

/// Mở gói chỉ cho chia sẻ đọc, kiểm cỡ + SHA-256 trên đúng handle đó. Dùng cả ngay trước khi cài (tệp trong thư mục đệm
/// có thể đã bị đổi từ lần tải).
pub fn open_verified(path: &Path, package: &Package) -> Result<VerifiedPackage, UpdateError> {
    let mut file = open_shared_read(path).map_err(|_| UpdateError::Io)?;
    let (n, hex) = hash_reader(&mut file).map_err(|_| UpdateError::Io)?;
    if n != package.size || hex != package.sha256 {
        return Err(UpdateError::HashMismatch);
    }
    std::io::Seek::rewind(&mut file).map_err(|_| UpdateError::Io)?;
    Ok(VerifiedPackage {
        path: path.to_owned(),
        package: package.clone(),
        file,
    })
}

/// Xoá mọi tệp tạm của cập nhật trong `dir` (gói, `.part`). Gọi khi huỷ/lỗi và ở lần mở đầu tiên sau khi cập nhật.
pub fn clean(dir: &Path) {
    let Ok(rd) = std::fs::read_dir(dir) else {
        return;
    };
    for e in rd.flatten() {
        let name = e.file_name();
        let name = name.to_string_lossy();
        if name.starts_with(&format!("{PRODUCT}_")) || name.starts_with(&format!("{PRODUCT}-cli_"))
        {
            let _ = std::fs::remove_file(e.path());
        }
    }
}

struct Endpoints<'a> {
    base: &'a str,
    keys: &'a [PinnedKey],
    https_only: bool,
}

const PRODUCTION: Endpoints<'static> = Endpoints {
    base: RELEASE_BASE,
    keys: keys::UPDATER,
    https_only: true,
};

/// Toàn bộ bước 1-3: trả gói đã kiểm trong `dir`. `progress(đã_tải, tổng)` gọi sau mỗi khối; `cancel` ⇒ dừng ngay.
/// Lỗi/huỷ ⇒ không còn tệp tạm nào trong `dir`.
pub async fn fetch(
    dir: &Path,
    target: Target,
    latest: &str,
    current: &str,
    cancel: &CancellationToken,
    progress: &mut (dyn FnMut(u64, u64) + Send),
) -> Result<VerifiedPackage, UpdateError> {
    fetch_with(&PRODUCTION, dir, target, latest, current, cancel, progress).await
}

async fn fetch_with(
    ep: &Endpoints<'_>,
    dir: &Path,
    target: Target,
    latest: &str,
    current: &str,
    cancel: &CancellationToken,
    progress: &mut (dyn FnMut(u64, u64) + Send),
) -> Result<VerifiedPackage, UpdateError> {
    let latest = checked_latest(latest, current)?;
    let r = tokio::select! {
        r = run(ep, dir, target, &latest, current, progress) => r,
        () = cancel.cancelled() => Err(UpdateError::Cancelled),
    };
    // Băm lần cuối nằm NGOÀI `select!`: bỏ dở `spawn_blocking` thì luồng nền còn giữ handle, Windows không xoá được tệp.
    let r = match r {
        Ok((path, pkg)) => tokio::task::spawn_blocking(move || open_verified(&path, &pkg))
            .await
            .unwrap_or(Err(UpdateError::Io)),
        Err(e) => Err(e),
    };
    // Bấm Huỷ trong lúc băm vẫn là huỷ (`and_then` thả handle trước khi dọn).
    let r = r.and_then(|v| {
        if cancel.is_cancelled() {
            Err(UpdateError::Cancelled)
        } else {
            Ok(v)
        }
    });
    if r.is_err() {
        clean(dir);
    }
    r
}

async fn run(
    ep: &Endpoints<'_>,
    dir: &Path,
    target: Target,
    latest: &str,
    current: &str,
    progress: &mut (dyn FnMut(u64, u64) + Send),
) -> Result<(PathBuf, Package), UpdateError> {
    let client = client(ep.https_only)?;
    let (d_url, s_url, a_url) = urls(ep.base, target, latest);
    let sig = get_small(&client, &s_url, MAX_SIGNATURE_BYTES).await?;
    let body = get_small(&client, &d_url, MAX_DESCRIPTOR_BYTES).await?;
    let pkg = verify_descriptor_with(&body, &sig, ep.keys, target, latest, current)?;

    std::fs::create_dir_all(dir).map_err(|_| UpdateError::Io)?;
    clean(dir);
    let part = dir.join(format!("{}.part", pkg.asset));
    download(&client, &a_url, &part, &pkg, progress).await?;
    let done = dir.join(&pkg.asset);
    std::fs::rename(&part, &done).map_err(|_| UpdateError::Io)?;
    Ok((done, pkg))
}

/// Chỉ theo chuyển hướng HTTPS (cổng chuẩn) tới đúng host trong [`ALLOWED_HOSTS`].
fn redirect_allowed(url: &reqwest::Url) -> bool {
    url.scheme() == "https"
        && url.port().is_none()
        && url.host_str().is_some_and(|h| ALLOWED_HOSTS.contains(&h))
}

fn client(https_only: bool) -> Result<reqwest::Client, UpdateError> {
    let policy = reqwest::redirect::Policy::custom(move |a| {
        if a.previous().len() < 5 && (!https_only || redirect_allowed(a.url())) {
            a.follow()
        } else {
            a.stop()
        }
    });
    client_builder(https_only)
        .redirect(policy)
        .connect_timeout(CONNECT_TIMEOUT)
        .read_timeout(READ_TIMEOUT)
        .build()
        .map_err(|_| UpdateError::Network)
}

/// Phần chung của client tải gói và client đọc bản kê.
fn client_builder(https_only: bool) -> reqwest::ClientBuilder {
    let _ = rustls::crypto::aws_lc_rs::default_provider().install_default();
    let builder = reqwest::Client::builder();
    // Android: bộ kiểm chứng chỉ của hệ thống cần khởi tạo JNI ⇒ dùng gốc tin Mozilla đóng gói sẵn.
    #[cfg(target_os = "android")]
    let builder = builder.tls_certs_only(
        webpki_root_certs::TLS_SERVER_ROOT_CERTS
            .iter()
            .filter_map(|c| reqwest::Certificate::from_der(c.as_ref()).ok()),
    );
    builder
        .https_only(https_only)
        .user_agent(concat!("lotus-share-updater/", env!("CARGO_PKG_VERSION")))
        .pool_max_idle_per_host(1)
}

async fn get_small(
    client: &reqwest::Client,
    url: &str,
    cap: usize,
) -> Result<Vec<u8>, UpdateError> {
    let mut resp = client
        .get(url)
        .send()
        .await
        .map_err(|_| UpdateError::Network)?;
    if resp.status() != reqwest::StatusCode::OK {
        return Err(UpdateError::Network);
    }
    if resp.content_length().is_some_and(|n| n > cap as u64) {
        return Err(UpdateError::TooLarge);
    }
    let mut buf = Vec::new();
    while let Some(chunk) = resp.chunk().await.map_err(|_| UpdateError::Network)? {
        if buf.len() + chunk.len() > cap {
            return Err(UpdateError::TooLarge);
        }
        buf.extend_from_slice(&chunk);
    }
    Ok(buf)
}

async fn download(
    client: &reqwest::Client,
    url: &str,
    dest: &Path,
    pkg: &Package,
    progress: &mut (dyn FnMut(u64, u64) + Send),
) -> Result<(), UpdateError> {
    let size = pkg.size;
    let mut resp = client
        .get(url)
        .send()
        .await
        .map_err(|_| UpdateError::Network)?;
    if resp.status() != reqwest::StatusCode::OK {
        return Err(UpdateError::Network);
    }
    match resp.content_length() {
        Some(n) if n > size => return Err(UpdateError::TooLarge),
        Some(n) if n < size => return Err(UpdateError::HashMismatch),
        _ => {}
    }
    // Tệp đồng bộ: huỷ (bỏ future) đóng handle ngay, nên `clean` xoá được tệp tạm cả trên Windows.
    // `create_new`: không theo liên kết mềm `.part` ai đó cài sẵn sau `clean`.
    let mut f = std::fs::OpenOptions::new()
        .write(true)
        .create_new(true)
        .open(dest)
        .map_err(|_| UpdateError::Io)?;
    let mut h = Sha256::new();
    let mut got: u64 = 0;
    progress(0, size);
    while let Some(chunk) = resp.chunk().await.map_err(|_| UpdateError::Network)? {
        got += chunk.len() as u64;
        if got > size {
            return Err(UpdateError::TooLarge);
        }
        h.update(&chunk);
        f.write_all(&chunk).map_err(|_| UpdateError::Io)?;
        progress(got, size);
    }
    f.sync_all().map_err(|_| UpdateError::Io)?;
    drop(f);
    // Kiểm sớm trên luồng tải; phép kiểm quyết định là [`open_verified`] trên tệp đã đổi tên.
    if got != size || crate::crypto::hash::to_hex(&h.finalize()) != pkg.sha256 {
        return Err(UpdateError::HashMismatch);
    }
    Ok(())
}

#[cfg(test)]
mod tests;
