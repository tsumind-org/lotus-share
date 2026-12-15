//! Cập nhật một chạm (ADR-0004 mục 2.1): Dart chỉ làm giao diện. Phép kiểm chữ ký, băm và gói đã kiểm nằm hẳn ở Rust -
//! Dart không đưa vào được URL, khoá hay giá trị băm nào.

use crate::api::cancel::RsCancellationToken;
use crate::frb_generated::StreamSink;
use flutter_rust_bridge::frb;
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
