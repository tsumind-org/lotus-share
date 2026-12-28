//! Cập nhật một chạm (ADR-0004 mục 2.1): Dart chỉ làm giao diện. Phép kiểm chữ ký, băm và gói đã kiểm nằm hẳn ở Rust -
//! Dart không đưa vào được URL, khoá hay giá trị băm nào.

use crate::api::cancel::RsCancellationToken;
use crate::frb_generated::StreamSink;
use flutter_rust_bridge::frb;
use localsend::update::versions::{self, SignedManifest};
use localsend::update::{Target, UpdateError, VerifiedPackage};
use std::path::Path;
use std::sync::Mutex;
use std::sync::atomic::{AtomicBool, Ordering};

/// Lý do dừng; mọi lý do đều giữ nguyên bản đang chạy.
#[derive(Clone, Copy)]
pub enum RsUpdateError {
    /// Không có gói cho nền tảng/kiến trúc này, hoặc thư mục đệm không phải thư mục `update`.
    Unsupported,
    /// Đang có một lượt tải khác (Thử lại khi lượt trước chưa xong).
    Busy,
    NotNewer,
    Network,
    TooLarge,
    BadSignature,
    Mismatch,
    HashMismatch,
    Cancelled,
    Io,
}

impl From<UpdateError> for RsUpdateError {
    fn from(e: UpdateError) -> Self {
        match e {
            UpdateError::NotNewer => Self::NotNewer,
            UpdateError::Network => Self::Network,
            UpdateError::TooLarge => Self::TooLarge,
            UpdateError::BadSignature => Self::BadSignature,
            UpdateError::Mismatch => Self::Mismatch,
            UpdateError::HashMismatch => Self::HashMismatch,
            UpdateError::Cancelled => Self::Cancelled,
            UpdateError::Io => Self::Io,
        }
    }
}

#[derive(Clone)]
pub enum RsUpdateEvent {
    /// Số byte đã tải trên tổng số (đã giãn nhịp, không báo mọi khối).
    Progress { received: u64, total: u64 },
    /// Gói đã kiểm, [RsUpdater] đang giữ handle. Luôn là sự kiện cuối.
    Ready {
        path: String,
        version: String,
        /// SHA-256 đã kiểm (hex thường) - Android băm lại trên luồng ghi vào phiên cài đặt (ADR-0004 mục 2.6).
        sha256: String,
    },
    /// Đã dừng, không còn tệp tạm. Luôn là sự kiện cuối.
    Failed { reason: RsUpdateError },
}

/// Giữ gói đã kiểm (kèm handle chống tráo tệp) từ lúc tải xong tới lúc giao trình cài.
pub struct RsUpdater {
    pub(crate) package: Mutex<Option<VerifiedPackage>>,
    pub(crate) busy: AtomicBool,
}

/// Thả cờ "đang tải" khi lượt tải kết thúc theo mọi đường (kể cả bị bỏ giữa chừng).
struct BusyGuard<'a>(&'a AtomicBool);

impl Drop for BusyGuard<'_> {
    fn drop(&mut self) {
        self.0.store(false, Ordering::Release);
    }
}

/// Chỉ nhận thư mục đệm tên `update` (`...\Cache\update`, Android `cacheDir/update`): `clean` xoá theo tiền tố tên tệp,
/// truyền nhầm thư mục Tải về sẽ xoá tệp người dùng.
fn is_update_dir(dir: &Path) -> bool {
    dir.is_absolute() && dir.file_name().is_some_and(|n| n == "update")
}

#[frb(sync)]
pub fn create_updater() -> RsUpdater {
    RsUpdater {
        package: Mutex::new(None),
        busy: AtomicBool::new(false),
    }
}

impl RsUpdater {
    /// Tải + kiểm gói của phiên bản [latest] vào [dir]. [platform]/[arch] theo mô tả gói (vd. `windows`/`x64`).
    ///
    /// Lỗi đi qua [RsUpdateEvent::Failed], không qua lỗi của stream (xem `hash_file` về lỗi trả từ hàm có [StreamSink]).
    #[allow(clippy::too_many_arguments)]
    pub async fn fetch(
        &self,
        sink: StreamSink<RsUpdateEvent>,
        dir: String,
        platform: String,
        arch: String,
        latest: String,
        current: String,
        cancel_token: &RsCancellationToken,
    ) {
        if self.busy.swap(true, Ordering::AcqRel) {
            let _ = sink.add(RsUpdateEvent::Failed {
                reason: RsUpdateError::Busy,
            });
            return;
        }
        let _busy = BusyGuard(&self.busy);
        // Thả gói cũ trước: handle đang giữ chặn việc dọn thư mục trên Windows.
        self.release();
        let target =
            Target::from_parts(&platform, &arch).filter(|_| is_update_dir(Path::new(&dir)));
        let Some(target) = target else {
            let _ = sink.add(RsUpdateEvent::Failed {
                reason: RsUpdateError::Unsupported,
            });
            return;
        };

        let mut last_emit = None::<std::time::Instant>;
        let mut progress = |received: u64, total: u64| {
            let now = std::time::Instant::now();
            let recent = last_emit
                .is_some_and(|t| now.duration_since(t) < std::time::Duration::from_millis(50));
            if recent && received != total {
                return;
            }
            last_emit = Some(now);
            let _ = sink.add(RsUpdateEvent::Progress { received, total });
        };
        let result = localsend::update::fetch(
            Path::new(&dir),
            target,
            &latest,
            &current,
            &cancel_token.inner,
            &mut progress,
        )
        .await;

        let event = match result {
            Ok(package) => {
                let event = RsUpdateEvent::Ready {
                    path: package.path.to_string_lossy().into_owned(),
                    version: package.package.version.clone(),
                    sha256: package.package.sha256.clone(),
                };
                *self.package.lock().unwrap_or_else(|e| e.into_inner()) = Some(package);
                event
            }
            Err(e) => RsUpdateEvent::Failed { reason: e.into() },
        };
        let _ = sink.add(event);
    }

    /// Windows: chạy ngầm bộ cài Inno đã kiểm (ADR-0004 mục 2.4) rồi để Dart thoát app; bộ cài tự mở lại app (`/MOLAI=1`,
    /// APP_INTEGRITY.md 2.7.2). Tiến trình bộ cài được tạo trong lúc lõi còn giữ handle chỉ-chia-sẻ-đọc đã băm (chống tráo tệp);
    /// đường dẫn lấy từ gói đã kiểm, Dart không đưa vào được. Trả `None` khi bộ cài đã chạy.
    #[frb(sync)]
    pub fn install_windows(&self) -> Option<RsUpdateError> {
        let guard = self.package.lock().unwrap_or_else(|e| e.into_inner());
        let Some(package) = guard.as_ref() else {
            return Some(RsUpdateError::Unsupported);
        };
        // Tên gói đã kiểm khớp khuôn của đích (lõi `Target::asset_name`): chỉ bộ cài Windows mang đuôi `-setup.exe`.
        if !package.package.asset.ends_with("-setup.exe") {
            return Some(RsUpdateError::Unsupported);
        }
        match spawn_inno(&package.path) {
            Ok(()) => None,
            Err(e) => {
                tracing::warn!("Không chạy được bộ cài: {e}");
                Some(RsUpdateError::Io)
            }
        }
    }

    /// Thả gói đang giữ (đóng handle); không xoá tệp - dùng [clean_update_cache].
    #[frb(sync)]
    pub fn release(&self) {
        self.package
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .take();
    }
}

/// Xoá gói cập nhật còn sót trong [dir] (lần mở đầu tiên sau khi cập nhật).
pub fn clean_update_cache(dir: String) {
    if is_update_dir(Path::new(&dir)) {
        localsend::update::clean(Path::new(&dir));
    }
}

/// Bản kê phiên bản chung + chữ ký, đúng từng byte đã nhận. Dart chỉ lưu và đưa lại; phép kiểm luôn ở Rust.
pub struct RsSignedManifest {
    pub body: String,
    pub sig: String,
}

impl From<RsSignedManifest> for SignedManifest {
    fn from(m: RsSignedManifest) -> Self {
        Self {
            body: m.body,
            sig: m.sig,
        }
    }
}

/// Kết luận cho bản đang chạy: phiên bản mới nhất của kênh + số bản đang chậm (`0` = mới nhất).
pub struct RsVersionStatus {
    pub latest: String,
    pub behind: u32,
    /// Phải khoá; `false` mà `behind > 0` thì chỉ nhắc (App Store, APP_INTEGRITY.md 2.2.2).
    pub must_update: bool,
}

/// Kiểm lại bản kê đã lưu (chữ ký, hạn) rồi so với bản đang chạy; không mạng. `None` = không biết ⇒ không khoá.
#[frb(sync)]
pub fn evaluate_version_manifest(
    manifest: RsSignedManifest,
    channel: String,
    platform: String,
    current: String,
) -> Option<RsVersionStatus> {
    versions::evaluate(&manifest.into(), &channel, &platform, &current).map(|s| RsVersionStatus {
        latest: s.latest,
        behind: s.behind,
        must_update: s.must_update,
    })
}

/// Tải bản kê mới từ địa chỉ ghim trong lõi; từ chối bản ký trước [cached]. `None` = giữ bản đã lưu.
pub async fn refresh_version_manifest(
    cached: Option<RsSignedManifest>,
) -> Option<RsSignedManifest> {
    let cached = cached.map(SignedManifest::from);
    versions::refresh(cached.as_ref())
        .await
        .map(|m| RsSignedManifest {
            body: m.body,
            sig: m.sig,
        })
}

/// Tham số cài ngầm (ADR-0004 mục 2.4): không giao diện, không hộp thoại, tự đóng app nếu còn chạy, mở lại sau khi cài.
pub(crate) const INNO_ARGS: [&str; 5] = [
    "/VERYSILENT",
    "/SUPPRESSMSGBOXES",
    "/NORESTART",
    "/CLOSEAPPLICATIONS",
    "/MOLAI=1",
];

/// Nhật ký của bộ cài cạnh thư mục `update` (không nằm trong đó: [clean_update_cache] không xoá nó), để tra khi mở lại lỗi.
fn inno_log_arg(installer: &Path) -> Option<String> {
    let cache = installer.parent()?.parent()?;
    Some(format!("/LOG={}", cache.join("cap-nhat.log").display()))
}

#[cfg(windows)]
fn spawn_inno(installer: &Path) -> std::io::Result<()> {
    let mut cmd = std::process::Command::new(installer);
    cmd.args(INNO_ARGS);
    if let Some(log) = inno_log_arg(installer) {
        cmd.arg(log);
    }
    cmd.spawn().map(|_| ())
}

#[cfg(not(windows))]
fn spawn_inno(_installer: &Path) -> std::io::Result<()> {
    Err(std::io::Error::from(std::io::ErrorKind::Unsupported))
}

/// Lệnh PowerShell cố định (không ghép chuỗi nào từ ngoài): chờ app thoát, `scoop update lotus-share`, rồi mở lại app đúng
/// một lần từ thư mục Scoop (APP_INTEGRITY.md 2.7 bảng kênh "Windows - winget / Scoop", 2.7.2). PID và đường dẫn tệp chạy lấy từ biến môi trường.
pub(crate) const SCOOP_SCRIPT: &str = "$ErrorActionPreference = 'Continue'; \
Wait-Process -Id ([int]$env:LOTUS_SHARE_PID) -Timeout 120 -ErrorAction SilentlyContinue; \
scoop update lotus-share *> $null; \
$p = scoop prefix lotus-share; \
$exe = if ($p) { Join-Path $p 'lotus_share.exe' } else { $env:LOTUS_SHARE_EXE }; \
Start-Process -FilePath $exe";

/// Windows - bản cài qua Scoop: chạy ngầm trình quản lý gói (không tự ghi đè tệp do Scoop quản lý) rồi để Dart thoát app.
/// Trả `None` khi đã giao việc cho tiến trình nền.
#[frb(sync)]
pub fn run_scoop_update() -> Option<RsUpdateError> {
    match spawn_scoop() {
        Ok(()) => None,
        Err(e) => {
            tracing::warn!("Không chạy được scoop update: {e}");
            Some(RsUpdateError::Unsupported)
        }
    }
}

#[cfg(windows)]
fn spawn_scoop() -> std::io::Result<()> {
    use std::os::windows::process::CommandExt;
    const CREATE_NO_WINDOW: u32 = 0x0800_0000;
    let root = std::env::var_os("SystemRoot").ok_or(std::io::ErrorKind::NotFound)?;
    let ps = Path::new(&root).join(r"System32\WindowsPowerShell\v1.0\powershell.exe");
    std::process::Command::new(ps)
        .args([
            "-NoProfile",
            "-NonInteractive",
            "-ExecutionPolicy",
            "Bypass",
            "-Command",
            SCOOP_SCRIPT,
        ])
        .env("LOTUS_SHARE_PID", std::process::id().to_string())
        // Không gọi được Scoop thì mở lại chính bản đang chạy.
        .env("LOTUS_SHARE_EXE", std::env::current_exe()?)
        .creation_flags(CREATE_NO_WINDOW)
        .spawn()
        .map(|_| ())
}

#[cfg(not(windows))]
fn spawn_scoop() -> std::io::Result<()> {
    Err(std::io::Error::from(std::io::ErrorKind::Unsupported))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn inno_log_nam_canh_thu_muc_update() {
        let p = Path::new("/tmp/Cache/update/lotus-share_26.12.0101_windows-x64-setup.exe");
        assert_eq!(
            inno_log_arg(p).as_deref(),
            Some("/LOG=/tmp/Cache/cap-nhat.log")
        );
    }

    #[test]
    fn inno_tu_mo_lai_va_khong_giao_dien() {
        for a in ["/VERYSILENT", "/SUPPRESSMSGBOXES", "/MOLAI=1"] {
            assert!(INNO_ARGS.contains(&a));
        }
    }

    #[test]
    fn lenh_scoop_khong_ghep_chuoi_ngoai() {
        // Giá trị ngoài duy nhất (PID) đi qua biến môi trường; không có chỗ định dạng nào trong lệnh.
        assert!(SCOOP_SCRIPT.contains("$env:LOTUS_SHARE_PID"));
        assert!(SCOOP_SCRIPT.contains("scoop update lotus-share"));
    }

    #[test]
    fn khong_co_goi_thi_khong_cai() {
        let u = create_updater();
        assert!(matches!(
            u.install_windows(),
            Some(RsUpdateError::Unsupported)
        ));
    }
}
