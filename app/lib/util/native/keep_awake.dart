import 'dart:async';

import 'package:logging/logging.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

final _logger = Logger('KeepAwake');

/// Giữ sáng màn hình khi còn ít nhất một màn cần. Màn truyền cũ đóng sau khi màn mới mở MUST NOT tắt giữ sáng của màn mới:
/// trên iPhone, màn hình khoá là việc truyền bị ngắt.
///
/// Chỉ bật khi có người giữ đầu tiên và tắt khi hết người giữ: trên Linux mỗi lần bật là một khoá riêng, bật nhiều lần là rò khoá.
class KeepAwake {
  final Future<void> Function() enable;
  final Future<void> Function() disable;
  final _holders = <Object>{};

  KeepAwake({required this.enable, required this.disable});

  static final instance = KeepAwake(enable: WakelockPlus.enable, disable: WakelockPlus.disable);

  void hold(Object holder) {
    if (_holders.add(holder) && _holders.length == 1) {
      unawaited(_run(enable));
    }
  }

  /// Gọi nhiều lần cho cùng một [holder] cũng được.
  void release(Object holder) {
    if (_holders.remove(holder) && _holders.isEmpty) {
      unawaited(_run(disable));
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      _logger.warning('Could not change screen wakelock', e);
    }
  }
}
