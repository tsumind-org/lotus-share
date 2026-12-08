//! Cầu nối duy nhất được phép dùng `unsafe` trong crate (NN1b, `LANGUAGE_SELECTION.md` 5.2 quy tắc 3).
//!
//! Trên Android, tệp do Storage Access Framework cấp đến lõi dưới dạng số mô tả tệp (`RawFd`) qua FFI
//! (`FileContent::Fd`, `FileUploadTarget::Fd`). Quy ước sở hữu: bên tạo giá trị `Fd` (phía Dart/Kotlin, đã
//! `detachFd()`) chuyển trọn quyền sở hữu số mô tả cho lõi và không dùng hay đóng nó nữa. Mỗi giá trị `Fd`
//! chỉ được tiêu thụ đúng một lần: `RawFd` là `Copy` nên bảo đảm nằm ở chỗ gọi - mọi nhánh `match` lấy `FileContent`/`FileUploadTarget`
//! theo giá trị (enum không `Clone`) và gọi hàm này đúng một lần. Không gọi ở nơi khác; `#[allow(unsafe_code)]` chỉ được có ở tệp này.

#![allow(unsafe_code)]

use std::os::fd::{FromRawFd, RawFd};

/// Nhận quyền sở hữu `fd` và bọc thành [`tokio::fs::File`]; tệp tự đóng khi bị huỷ.
///
/// Chỉ gọi với `fd` lấy ra từ `FileContent::Fd` / `FileUploadTarget::Fd`, đúng một lần cho mỗi giá trị.
pub(crate) fn tiep_nhan_fd(fd: RawFd) -> tokio::fs::File {
    // SAFETY: theo quy ước sở hữu ở đầu mô-đun, `fd` là số mô tả đang mở do bên gọi FFI chuyển giao riêng
    // cho lõi; không nơi nào khác giữ hay đóng nó, nên `File` trở thành chủ duy nhất và đóng đúng một lần.
    let std_file = unsafe { std::fs::File::from_raw_fd(fd) };
    tokio::fs::File::from_std(std_file)
}
