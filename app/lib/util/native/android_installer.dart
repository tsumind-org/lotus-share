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

/// Gói đã tải là gì so với app đang chạy (ADR-0004 mục 2.10).
enum AndroidUpdateKind {
  /// Cài đè chính app.
  self,

  /// Lotus Share mang tên gói mới: cài thành ứng dụng thứ hai, dữ liệu không tự sang.
  successor,
}

/// `null` ⇒ gói không qua phép kiểm lần hai.
Future<AndroidUpdateKind?> inspectUpdateAndroid(String path) async =>
    AndroidUpdateKind.values.asNameMap()[await _methodChannel.invokeMethod<String>('inspectUpdate', {'path': path})];

/// Lotus Share mang tên gói mới, đúng chứng thư, đã có trên máy.
Future<bool> isSuccessorInstalledAndroid() async => await _methodChannel.invokeMethod<bool>('isSuccessorInstalled') ?? false;

Future<bool> openSuccessorAndroid() async => await _methodChannel.invokeMethod<bool>('openSuccessor') ?? false;

/// Trang thông tin ứng dụng của Android, nơi có nút Gỡ cài đặt.
Future<bool> openOwnAppDetailsAndroid() async => await _methodChannel.invokeMethod<bool>('openOwnAppDetails') ?? false;

/// Bản mang tên gói cũ còn trên máy (ADR-0004 mục 2.10); chỉ đúng ở ứng dụng mang tên mới.
Future<bool> isPredecessorInstalledAndroid() async => await _methodChannel.invokeMethod<bool>('isPredecessorInstalled') ?? false;

/// Trang thông tin ứng dụng của bản cũ, nơi có nút Gỡ cài đặt.
Future<bool> openPredecessorDetailsAndroid() async => await _methodChannel.invokeMethod<bool>('openPredecessorDetails') ?? false;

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
