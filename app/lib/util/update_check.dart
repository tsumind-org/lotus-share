import 'dart:convert';
import 'dart:io';

import 'package:localsend_app/config/fork_config.dart';
import 'package:logging/logging.dart';
import 'package:meta/meta.dart';

final _logger = Logger('UpdateCheck');

/// Tệp phiên bản do website phát hành (nguồn `website/public/phien-ban-v2.json`). Địa chỉ cố định trong ứng dụng; liên kết
/// tải về cũng cố định ([updateDownloadUrl]) - không bao giờ lấy URL từ nội dung tệp, nên tệp bị sửa cũng không dẫn
/// người dùng tới nơi khác.
///
/// KHÔNG đọc `/phien-ban.json`: tệp đó dành cho bản 26.11.1901 trở về trước và mang số build nhân 10, vì APK tách ABI cũ so
/// thẳng versionCode 9 chữ số (`docs/vi/CAP-NHAT-BAT-BUOC.md` mục 1.1) - đọc nhầm là báo bản mới mãi mãi.
///
/// Đọc host mới trước; lỗi (DNS, HTTP khác 200, sai định dạng) thì thử host cũ (tới TM11).
const updateManifestUrls = ['$forkHomepageUrl/phien-ban-v2.json', '$forkLegacyHomepageUrl/phien-ban-v2.json'];
const updateDownloadUrl = '$forkHomepageUrl/tai-ve/';

/// Nội dung tệp phiên bản đã kiểm.
class UpdateManifest {
  /// Tên phiên bản mới nhất để hiển thị, vd "2.0.0".
  final String latestVersion;

  /// Số build của bản mới nhất.
  final int latestBuild;

  /// Số build thấp nhất còn được dùng. Bản thấp hơn bị chặn tới khi cập nhật.
  final int minimumBuild;

  /// Trường tuỳ chọn `ganDay`: số build các bản đã phát hành gần đây, giảm dần, `[0]` == [latestBuild], tối đa 10 - dùng
  /// đếm số bản chậm cho huy hiệu (APP_INTEGRITY.md 2.6, tương đương `recent` của bản kê chung). Thiếu hoặc sai ⇒ `null`.
  final List<int>? recentBuilds;

  const UpdateManifest({
    required this.latestVersion,
    required this.latestBuild,
    required this.minimumBuild,
    this.recentBuilds,
  });

  /// Đọc và kiểm chặt; sai định dạng thì trả `null` (coi như không có thông tin, không chặn ai).
  static UpdateManifest? tryParse(String body) {
    try {
      final json = jsonDecode(body);
      if (json is! Map<String, dynamic> || json['schema'] != 1) {
        return null;
      }
      final version = json['phienBan'];
      final latest = json['moiNhat'];
      final minimum = json['toiThieu'];
      if (version is! String || !RegExp(r'^\d+\.\d+\.\d+$').hasMatch(version)) {
        return null;
      }
      if (latest is! int || minimum is! int || minimum < 1 || latest < minimum) {
        return null;
      }
      return UpdateManifest(
        latestVersion: version,
        latestBuild: latest,
        minimumBuild: minimum,
        recentBuilds: _parseRecent(json['ganDay'], latest),
      );
    } catch (_) {
      return null;
    }
  }
}

/// `ganDay` sai (không giảm dần, trùng, phần tử đầu khác `moiNhat`, quá 10 mục) thì bỏ qua cả trường, không bỏ cả tệp:
/// huy hiệu lùi về cách đếm khi thiếu `recent` (vàng), các quyết định khác không đổi.
List<int>? _parseRecent(Object? raw, int latest) {
  if (raw is! List || raw.isEmpty || raw.length > 10) {
    return null;
  }
  final builds = <int>[];
  for (final item in raw) {
    if (item is! int || item < 1 || (builds.isNotEmpty && item >= builds.last)) {
      return null;
    }
    builds.add(item);
  }
  return builds.first == latest ? List.unmodifiable(builds) : null;
}

/// Mức huy hiệu "bản cũ" ở góc dưới phải biểu tượng (APP_INTEGRITY.md 2.6). Chỉ báo - không thay modal cập nhật.
enum UpdateBadgeLevel {
  none,

  /// Chậm đúng 1 bản phát hành.
  warning,

  /// Chậm từ 2 bản trở lên.
  critical,
}

/// `k` = số bản trong `ganDay` mới hơn bản đang chạy. Thiếu `ganDay` mà đang thấp hơn bản mới nhất ⇒ `k` = 1: khuôn
/// `YY.M.DDNN` là ngày nên không đoán số bản bằng hiệu số build. Không biết bản đang chạy hoặc không có tệp phiên bản ⇒
/// không huy hiệu (không biết thì không báo).
UpdateBadgeLevel updateBadgeLevel({required int? currentBuild, required UpdateManifest? manifest}) {
  if (currentBuild == null || manifest == null) {
    return UpdateBadgeLevel.none;
  }
  final recent = manifest.recentBuilds;
  final k = recent == null ? (currentBuild < manifest.latestBuild ? 1 : 0) : recent.where((b) => b > currentBuild).length;
  return switch (k) {
    0 => UpdateBadgeLevel.none,
    1 => UpdateBadgeLevel.warning,
    _ => UpdateBadgeLevel.critical,
  };
}

/// Số build phát hành (8 chữ số, vd. 26111901) từ số mà nền tảng báo. APK Android mang `build * 10 + mã ABI`
/// (`android/app/build.gradle`); không bỏ chữ số cuối thì máy đó không bao giờ thấy bản mới. Cũng dùng cho mức tối thiểu mà bản
/// cũ đã lưu từ `/phien-ban.json` (số nhân 10): giữ nguyên thì bản mới cài đè tự khoá mình.
int? releaseBuild(int? installed) {
  if (installed == null || installed < 100000000) {
    return installed;
  }
  return installed ~/ 10;
}

enum UpdateDecision {
  /// Đang dùng bản mới nhất (hoặc không có thông tin).
  upToDate,

  /// Có bản mới hơn, bản đang dùng chưa dưới mức tối thiểu.
  optional,

  /// Bản đang dùng thấp hơn mức tối thiểu: phải cập nhật mới dùng tiếp.
  required,
}

/// Quyết định theo số build hiện tại, [minimumBuild] (lớn nhất từng biết, kể cả đã lưu từ lần trước) và [latestBuild].
/// Số build không đọc được (bản tự build) thì không chặn.
UpdateDecision decideUpdate({
  required int? currentBuild,
  required int? minimumBuild,
  required int? latestBuild,
}) {
  if (currentBuild == null) {
    return UpdateDecision.upToDate;
  }
  if (minimumBuild != null && currentBuild < minimumBuild) {
    return UpdateDecision.required;
  }
  if (latestBuild != null && currentBuild < latestBuild) {
    return UpdateDecision.optional;
  }
  return UpdateDecision.upToDate;
}

/// Có bản mới là khoá ngay, không có Để sau (APP_INTEGRITY I2). Không tải được tệp phiên bản thì không khoá, trừ khi đã dưới mức
/// tối thiểu lưu từ trước.
bool locksApp(UpdateDecision decision) => decision != UpdateDecision.upToDate;

/// Tải tệp phiên bản, thử lần lượt [updateManifestUrls]. Không có mạng/Internet, quá giờ, sai định dạng ở mọi địa chỉ: trả
/// `null` (ứng dụng chạy bình thường - đây là ứng dụng mạng nội bộ, thường dùng khi không có Internet).
Future<UpdateManifest?> fetchUpdateManifest({
  @visibleForTesting List<Uri>? uris,
  Duration timeout = const Duration(seconds: 8),
}) async {
  for (final uri in uris ?? updateManifestUrls.map(Uri.parse)) {
    final manifest = await _fetchManifestFrom(uri, timeout);
    if (manifest != null) {
      return manifest;
    }
  }
  return null;
}

Future<UpdateManifest?> _fetchManifestFrom(Uri uri, Duration timeout) async {
  final client = HttpClient()
    ..connectionTimeout = timeout
    ..findProxy = HttpClient.findProxyFromEnvironment;
  try {
    final request = await client.getUrl(uri).timeout(timeout);
    request.followRedirects = false;
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close().timeout(timeout);
    if (response.statusCode != HttpStatus.ok) {
      _logger.info('Update manifest $uri: HTTP ${response.statusCode}');
      return null;
    }
    // Tệp chỉ vài trăm byte; giới hạn để không đọc nội dung lạ quá lớn.
    final bytes = <int>[];
    await for (final chunk in response.timeout(timeout)) {
      bytes.addAll(chunk);
      if (bytes.length > 16 * 1024) {
        return null;
      }
    }
    return UpdateManifest.tryParse(utf8.decode(bytes, allowMalformed: true));
  } catch (e) {
    _logger.info('Update manifest $uri unavailable: $e');
    return null;
  } finally {
    client.close(force: true);
  }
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
