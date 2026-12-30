import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:logging/logging.dart';

final _logger = Logger('LocalNetworkGuard');

/// iPhone: quyền Mạng cục bộ bị từ chối thì mọi kết nối trong Wi-Fi hỏng mà iOS không báo cho app.
///
/// - Bị từ chối: hiện lời hướng dẫn, một lần mỗi lần mở app.
/// - Vừa được cho phép: quét lại. Lượt quét lúc mở app chạy khi hộp xin quyền còn hiện nên không thấy máy nào.
///
/// iOS không cho biết "đã cho phép" hay "chưa trả lời", nên lần đầu quay lại app mà không bị chặn thì cũng quét lại một lần.
class LocalNetworkGuard {
  final Future<bool> Function() isDenied;
  final Future<void> Function() onDenied;
  final Future<void> Function() onAllowed;

  LocalNetworkGuard({required this.isDenied, required this.onDenied, required this.onAllowed});

  AppLifecycleListener? _lifecycle;
  bool _checking = false;
  bool _again = false;
  bool _wasDenied = false;
  bool _warned = false;
  bool _rescanned = false;

  Future<void> start() {
    // Đóng hộp xin quyền và quay lại từ Cài đặt đều là "resumed".
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_check(resumed: true)));
    return _check(resumed: false);
  }

  void dispose() {
    _lifecycle?.dispose();
    _lifecycle = null;
  }

  Future<void> _check({required bool resumed}) async {
    if (_checking) {
      _again = _again || resumed; // kết quả đang chờ có thể là của lúc chưa trả lời
      return;
    }
    _checking = true;
    try {
      var afterResume = resumed;
      do {
        _again = false;
        await _apply(denied: await isDenied(), resumed: afterResume);
        afterResume = true;
      } while (_again);
    } catch (e) {
      _logger.warning('Could not check local network permission', e);
    } finally {
      _checking = false;
    }
  }

  Future<void> _apply({required bool denied, required bool resumed}) async {
    if (denied) {
      _wasDenied = true;
      // Hộp xin quyền đang hiện thì app ở trạng thái "inactive": chờ người dùng trả lời, lúc quay lại sẽ kiểm tiếp.
      final state = WidgetsBinding.instance.lifecycleState;
      if (!_warned && (state == null || state == AppLifecycleState.resumed)) {
        _warned = true;
        unawaited(onDenied());
      }
      return;
    }
    if (_wasDenied || (resumed && !_rescanned)) {
      _wasDenied = false;
      _rescanned = true;
      await onAllowed();
    }
  }
}
