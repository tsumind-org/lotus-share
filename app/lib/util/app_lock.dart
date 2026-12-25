import 'package:localsend_app/provider/app_lock_provider.dart';
import 'package:localsend_app/provider/network/send_provider.dart';
import 'package:localsend_app/provider/network/server/server_provider.dart';
import 'package:localsend_isolates/isolate.dart';
import 'package:logging/logging.dart';
import 'package:refena_flutter/refena_flutter.dart';

final _logger = Logger('AppLock');

/// lotus-share: khoá ứng dụng và dừng cả việc đang chạy ngoài lớp phủ (APP_INTEGRITY.md 2.2.1): phiên gửi, máy chủ nhận tệp, khám phá
/// thiết bị. Lối vào mới (chia sẻ, kéo thả, dán, mở kèm tệp, bộ chọn tệp) tự bỏ qua theo [appLockProvider].
///
/// Không ném lỗi và không treo: một phần không dừng được thì phần khác vẫn dừng và modal vẫn phải hiện.
Future<void> lockApp(Ref ref, {Duration timeout = const Duration(seconds: 5)}) async {
  ref.notifier(appLockProvider).lock();
  Future<void> stop(String what, Future<void> Function() action) async {
    try {
      await action().timeout(timeout);
    } catch (e) {
      _logger.warning('Could not stop $what', e);
    }
  }

  await Future.wait([
    stop('sending', () async => ref.notifier(sendProvider).cancelActiveSessions()),
    stop('server', () => ref.notifier(serverProvider).lock()),
    stop('discovery', () => ref.redux(parentIsolateProvider).dispatchAsync(IsolateDiscoveryStopAction())),
  ]);
}
