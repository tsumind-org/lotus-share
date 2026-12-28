import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:localsend_app/provider/file_transfer_provider.dart';
import 'package:localsend_app/util/update_check.dart';
import 'package:localsend_isolates/model/session_status.dart';
import 'package:localsend_isolates/rust/api/update.dart';
import 'package:logging/logging.dart';

final _logger = Logger('UpdateGate');

/// Cổng phiên bản (APP_INTEGRITY.md 2.2, ADR-0004 mục 2.2): khi nào kiểm bản kê và khi nào khoá.
///
/// - Mở app: bản kê đã lưu cho biết có bản mới ⇒ khoá ngay, không chờ mạng; không thì tải bản kê mới.
/// - Đang chạy: kiểm lại mỗi 6 giờ và khi quay lại sau ít nhất 30 phút ở nền.
/// - iPhone (APP_INTEGRITY.md 2.2.2): có bản mới chỉ nhắc, tối đa một lần mỗi ngày; lõi Rust báo `mustUpdate` mới khoá.
/// - Không biết (mất mạng, chữ ký sai, bản kê hết hạn) ⇒ không khoá.
/// - Đang gửi/nhận tệp thì chờ truyền xong rồi mới khoá; trong lúc chờ không nhận phiên mới, và phiên kẹt không giữ cổng mở mãi.
class UpdateGate {
  static const recheckInterval = Duration(hours: 6);
  static const backgroundThreshold = Duration(minutes: 30);
  static const remindInterval = Duration(days: 1);

  final RsSignedManifest? Function() loadCached;
  final Future<void> Function(RsSignedManifest manifest) save;
  final RsVersionStatus? Function(RsSignedManifest manifest) evaluate;
  final Future<RsSignedManifest?> Function(RsSignedManifest? cached) refresh;
  final Future<void> Function(UpdateBadgeLevel level) onBadge;

  /// Đã quyết định khoá nhưng còn chờ truyền xong: ngừng nhận phiên mới.
  final void Function() onPendingLock;

  /// Dừng chức năng và hiện modal khoá; gọi nhiều nhất một lần. Giá trị đổi khi bản kê mới hơn bản đệm được tải sau lúc khoá.
  final Future<void> Function(ValueListenable<String> latest) onLock;

  /// Hiện lời nhắc đóng được: có bản mới nhưng chưa phải khoá.
  final Future<void> Function(String latest) onRemind;

  /// `false` khi đang truyền tệp hoặc đang hỏi nhận: hoãn lời nhắc, không che màn đó.
  final bool Function() canRemind;

  /// Lần nhắc gần nhất, còn lại sau khi đóng app.
  final DateTime? Function() loadLastReminder;
  final Future<void> Function(DateTime at) saveLastReminder;

  /// Dấu tiến độ của các phiên đang truyền, đổi khi có byte mới; `null` = không truyền gì.
  final Object? Function() transferProgress;
  final Duration transferPollInterval;

  /// Phiên không nhúc nhích lâu hơn mức này (máy kia mất mạng) thì không chờ nữa.
  final Duration transferStallLimit;
  final DateTime Function() now;

  UpdateGate({
    required this.loadCached,
    required this.save,
    required this.evaluate,
    required this.refresh,
    required this.onBadge,
    required this.onPendingLock,
    required this.onLock,
    required this.onRemind,
    required this.canRemind,
    required this.loadLastReminder,
    required this.saveLastReminder,
    required this.transferProgress,
    this.transferPollInterval = const Duration(seconds: 2),
    this.transferStallLimit = const Duration(minutes: 5),
    this.now = DateTime.now,
  });

  ValueNotifier<String>? _latest;
  String? _remind;
  bool _reminding = false;
  bool _checking = false;
  DateTime? _lastCheck;
  DateTime? _hiddenAt;
  Timer? _timer;
  AppLifecycleListener? _lifecycle;

  /// Đã quyết định khoá (có thể còn chờ truyền tệp xong).
  bool get isLocked => _latest != null;

  Future<void> start() async {
    // Nhịp ngắn hơn 6 giờ: máy ngủ thì đồng hồ của Timer đứng, giờ thật vẫn trôi.
    _timer = Timer.periodic(const Duration(minutes: 15), (_) => unawaited(onTick()));
    _lifecycle = AppLifecycleListener(onHide: onHidden, onShow: () => unawaited(onShown()));
    final cached = _loadCached();
    if (cached != null) {
      await _apply(cached);
    }
    // Kể cả khi đã khoá từ bản đệm: bản kê mới có thể chỉ tới bản cao hơn, hoặc đã rút lại bản nâng nhầm.
    await check();
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _lifecycle?.dispose();
    _lifecycle = null;
  }

  RsSignedManifest? _loadCached() {
    try {
      return loadCached();
    } catch (e) {
      _logger.warning('Could not read cached version manifest', e);
      return null;
    }
  }

  Future<void> check() async {
    if (_checking) {
      return;
    }
    _checking = true;
    try {
      final fresh = await refresh(_loadCached());
      if (fresh == null) {
        return; // [_lastCheck] giữ nguyên ⇒ thử lại ở nhịp kế
      }
      _lastCheck = now();
      await _apply(fresh);
      await save(fresh);
    } catch (e) {
      _logger.warning('Version check failed', e);
    } finally {
      _checking = false;
    }
  }

  Future<void> onTick() async {
    if (_elapsed(_lastCheck, recheckInterval)) {
      await check();
    }
    await _remindIfDue();
  }

  void onHidden() => _hiddenAt = now();

  Future<void> onShown() async {
    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    if (hiddenAt != null && _elapsed(hiddenAt, backgroundThreshold)) {
      await check();
    }
    await _remindIfDue();
  }

  /// Đồng hồ bị chỉnh lùi thì coi như đã tới hạn, không chờ tới mốc cũ.
  bool _elapsed(DateTime? since, Duration limit) {
    if (since == null) {
      return true;
    }
    final d = now().difference(since);
    return d.isNegative || d >= limit;
  }

  Future<void> _apply(RsSignedManifest manifest) async {
    final status = evaluate(manifest);
    if (status == null) {
      return;
    }
    // Quyết định khoá trước huy hiệu: lỗi vẽ huy hiệu không được làm mất modal.
    _remind = status.behind > 0 && !status.mustUpdate ? status.latest : null;
    if (status.mustUpdate) {
      final latest = _latest;
      if (latest != null) {
        latest.value = status.latest;
      } else {
        dispose();
        unawaited(_lock(_latest = ValueNotifier(status.latest)));
      }
    }
    try {
      await onBadge(updateBadgeLevel(status.behind));
    } catch (e) {
      _logger.warning('Could not show update badge', e);
    }
    await _remindIfDue();
  }

  Future<void> _remindIfDue() async {
    final latest = _remind;
    if (latest == null || isLocked || _reminding || !canRemind()) {
      return;
    }
    _reminding = true;
    try {
      if (!_elapsed(loadLastReminder(), remindInterval)) {
        _reminding = false;
        return;
      }
      await saveLastReminder(now());
      if (isLocked) {
        return; // khoá trong lúc ghi mốc: modal khoá thay lời nhắc
      }
    } catch (e) {
      // Không ghi được mốc: vẫn nhắc, [_reminding] giữ nguyên nên chỉ một lần trong lần mở này.
      _logger.warning('Could not save reminder time', e);
      if (!isLocked) {
        unawaited(onRemind(latest));
      }
      return;
    }
    // Không chờ người dùng đóng: lượt kiểm phiên bản phải chạy tiếp.
    unawaited(onRemind(latest).whenComplete(() => _reminding = false));
  }

  Future<void> _lock(ValueListenable<String> latest) async {
    var progress = transferProgress();
    if (progress != null) {
      onPendingLock();
      // Hai nhịp rảnh liên tiếp: giữa hai lần thử lại một tệp, phiên trông như đã xong.
      var idle = 0;
      var stalled = Duration.zero;
      while (idle < 2 && stalled < transferStallLimit) {
        await Future<void>.delayed(transferPollInterval);
        final next = transferProgress();
        idle = next == null ? idle + 1 : 0;
        stalled = next == progress ? stalled + transferPollInterval : Duration.zero;
        progress = next;
      }
    }
    await onLock(latest);
  }
}

/// Dấu tiến độ cho [UpdateGate.transferProgress] từ các phiên và trạng thái từng tệp.
Object? transferProgressOf(Iterable<(String, SessionStatus)> sessions, FileTransferNotifier files) {
  final sending = [
    for (final (id, status) in sessions)
      if (status == SessionStatus.sending) id,
  ];
  return sending.isEmpty ? null : [for (final id in sending) '$id ${files.getData()[id]}'].join('|');
}
