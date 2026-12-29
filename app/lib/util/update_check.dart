import 'package:localsend_app/config/fork_config.dart';

/// Trang tải về cố định trong ứng dụng - không bao giờ lấy URL từ bản kê phiên bản.
const updateDownloadUrl = '$forkHomepageUrl/download/';

/// Mức huy hiệu "bản cũ" ở góc dưới phải biểu tượng (APP_INTEGRITY.md 2.6). Chỉ báo - không thay modal cập nhật.
enum UpdateBadgeLevel {
  none,

  /// Chậm đúng 1 bản phát hành.
  warning,

  /// Chậm từ 2 bản trở lên.
  critical,
}

/// [behind] = số bản phát hành mới hơn bản đang chạy, lõi Rust đếm từ `recent` của bản kê (`update/versions.rs`).
UpdateBadgeLevel updateBadgeLevel(int behind) => switch (behind) {
  <= 0 => UpdateBadgeLevel.none,
  1 => UpdateBadgeLevel.warning,
  _ => UpdateBadgeLevel.critical,
};

/// Số build phát hành (8 chữ số, vd. 26111901) từ số mà nền tảng báo. APK Android mang `build * 10 + mã ABI`
/// (`android/app/build.gradle`).
int? releaseBuild(int? installed) {
  if (installed == null || installed < 100000000) {
    return installed;
  }
  return installed ~/ 10;
}

/// Số build phát hành của phiên bản `YY.M.DDNN`: `YYMMDDNN` (VERSIONING.md mục 2; test đối chiếu `pubspec.yaml`).
int? buildOfVersion(String version) {
  final m = RegExp(r'^(\d{2})\.(\d{1,2})\.(\d{4})$').firstMatch(version);
  return m == null ? null : int.parse('${m[1]}${m[2]!.padLeft(2, '0')}${m[3]}');
}

/// Màn hình đang mở lúc bấm Cập nhật ngay, lưu để bản mới mở lại đúng chỗ (APP_INTEGRITY.md 2.7.2).
String encodeUpdateResume({required String tabName, required int targetBuild}) => '$tabName|$targetBuild';

/// Đã bấm Cập nhật ngay nhưng lần mở này vẫn là bản cũ (bộ cài lỗi sau khi app thoát, Scoop chưa có bản mới, người dùng huỷ).
bool isUpdateIncomplete(String? value, {required int? currentBuild}) {
  final target = int.tryParse(value?.split('|').last ?? '');
  return target != null && currentBuild != null && currentBuild < target;
}

/// Tên tab cần mở lại, chỉ khi bản đang chạy đã lên tới bản đích (cài lỗi/huỷ rồi mở lại bản cũ ⇒ không đổi tab).
String? decodeUpdateResume(String? value, {required int? currentBuild}) {
  if (value == null || currentBuild == null) {
    return null;
  }
  final parts = value.split('|');
  if (parts.length != 2) {
    return null;
  }
  final target = int.tryParse(parts[1]);
  if (target == null || currentBuild < target || parts[0].isEmpty) {
    return null;
  }
  return parts[0];
}
