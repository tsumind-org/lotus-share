import 'package:flutter/services.dart';

const _methodChannel = MethodChannel('org.localsend.localsend_app/localsend');

enum AndroidInstallResult {
  /// Hệ điều hành đã cài. Cài đè chính app thì tiến trình thường bị dừng trước khi nhận được giá trị này.
  installed,

  /// Đang có một lượt cài khác.
  busy,

  /// Gói không qua phép kiểm lần hai (tên gói, phiên bản, chứng thư, SHA-256).
  rejected,

  /// Người dùng bấm huỷ ở màn xác nhận của Android.
  cancelled,

  /// Thiếu dung lượng hoặc không đọc/ghi được.
  storage,
  failed,
}

/// Đưa app về nền, giữ nguyên màn hình đang mở.
Future<void> moveAppToBackAndroid() => _methodChannel.invokeMethod<void>('moveToBack');

/// Kiến trúc của gói cập nhật cho máy này (`arm64`/`armv7`/`x64`); `null` ⇒ không tự cài được.
Future<String?> getUpdateArchAndroid() => _methodChannel.invokeMethod<String>('getUpdateArch');

/// Giao gói đã kiểm (đường dẫn và SHA-256 lấy từ `RsUpdateEvent.ready`) cho `PackageInstaller` (ADR-0004 mục 2.6).
Future<AndroidInstallResult> installUpdateAndroid({required String path, required String sha256}) async {
  try {
    await _methodChannel.invokeMethod<void>('installUpdate', {'path': path, 'sha256': sha256});
    return AndroidInstallResult.installed;
  } on PlatformException catch (e) {
    return switch (e.code) {
      'UPDATE_BUSY' => AndroidInstallResult.busy,
      'UPDATE_REJECTED' => AndroidInstallResult.rejected,
      'UPDATE_CANCELLED' => AndroidInstallResult.cancelled,
      'UPDATE_STORAGE' => AndroidInstallResult.storage,
      _ => AndroidInstallResult.failed,
    };
  }
}
