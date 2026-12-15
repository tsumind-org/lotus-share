import 'package:flutter/services.dart';
import 'package:logging/logging.dart';

final _logger = Logger('AppSignature');

const _methodChannel = MethodChannel('org.localsend.localsend_app/localsend');

/// lotus-share: chữ ký của chính bản đang chạy so với chứng thư phát hành đã ghim (APP_INTEGRITY 2.3, HD-0211).
enum AppSignature {
  official,

  /// Chữ ký khác chứng thư ghim, hoặc không đọc được (đóng an toàn).
  unofficial,
}

/// Android: so chứng thư ký APK (`PackageManager`) với vân tay ghim trong `UpdateInstaller.kt`.
/// Mọi kết quả khác `official` (kể cả lỗi kênh) ⇒ [AppSignature.unofficial].
Future<AppSignature> readAppSignatureAndroid() async {
  try {
    final status = await _methodChannel.invokeMethod<String>('getSelfSignature');
    if (status == 'official') {
      return AppSignature.official;
    }
    _logger.warning('App signature: $status');
  } catch (e) {
    _logger.warning('Could not read app signature', e);
  }
  return AppSignature.unofficial;
}
