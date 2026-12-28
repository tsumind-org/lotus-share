import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:localsend_app/util/native/android_installer.dart';
import 'package:localsend_app/util/update_channel.dart';
import 'package:localsend_isolates/rust/api/cancel.dart';
import 'package:localsend_isolates/rust/api/update.dart';
import 'package:logging/logging.dart';

final _logger = Logger('UpdateFlow');

/// Kết quả bước cài.
enum UpdateInstallOutcome {
  /// Đã giao trình cài/trình quản lý gói; app sắp thoát (Windows) hoặc hệ điều hành đang cài (Android).
  started,

  /// Người dùng bấm huỷ ở màn xác nhận của Android.
  cancelled,

  /// Gói không qua phép kiểm lần hai (Android: tên gói, phiên bản, chứng thư, SHA-256).
  rejected,

  /// Thiếu dung lượng / không ghi được.
  storage,
  busy,
  unsupported,
  failed,
}

/// Lý do dừng, hiện cho người dùng một câu (APP_INTEGRITY.md 2.7 bước 5).
enum UpdateFailure {
  network,

  /// Chữ ký, mô tả gói, băm, kích thước sai: gói đã bị xoá.
  integrity,
  notNewer,
  unsupported,
  storage,
  busy,
  installCancelled,
  installFailed,
}

/// Phần việc chạm hệ thống của luồng cập nhật, tách ra để test giao diện không cần lõi Rust.
abstract class UpdateBackend {
  /// Tải + kiểm gói (chỉ kênh có bước tải). Sự kiện cuối luôn là `ready` hoặc `failed`.
  Stream<RsUpdateEvent> download();

  /// Huỷ lượt tải đang chạy (lõi xoá tệp tạm).
  void cancel();

  /// Giao gói đã kiểm ([ready] = `null` với Scoop) cho trình cài của nền tảng.
  Future<UpdateInstallOutcome> install(RsUpdateEvent_Ready? ready);

  /// Android: gói cài đè chính app hay là Lotus Share mang tên gói mới; `null` ⇒ gói không qua phép kiểm.
  Future<AndroidUpdateKind?> inspect(RsUpdateEvent_Ready ready);

  /// Android: Lotus Share mang tên gói mới đã có trên máy.
  Future<bool> isNewAppInstalled();
  Future<bool> openNewApp();

  /// Rời modal: huỷ lượt tải còn chạy, thả gói đang giữ.
  void dispose();
}

UpdateFailure failureOf(RsUpdateError e) => switch (e) {
  RsUpdateError.network => UpdateFailure.network,
  RsUpdateError.tooLarge || RsUpdateError.badSignature || RsUpdateError.mismatch || RsUpdateError.hashMismatch => UpdateFailure.integrity,
  RsUpdateError.notNewer => UpdateFailure.notNewer,
  RsUpdateError.unsupported => UpdateFailure.unsupported,
  RsUpdateError.busy => UpdateFailure.busy,
  RsUpdateError.io => UpdateFailure.storage,
  // Huỷ do chính người dùng bấm: modal về trạng thái đầu, không coi là lỗi (xử lý ở [UpdateFlow]).
  RsUpdateError.cancelled => UpdateFailure.installCancelled,
};

UpdateFailure? failureOfInstall(UpdateInstallOutcome o) => switch (o) {
  UpdateInstallOutcome.started => null,
  UpdateInstallOutcome.cancelled => UpdateFailure.installCancelled,
  UpdateInstallOutcome.rejected => UpdateFailure.integrity,
  UpdateInstallOutcome.storage => UpdateFailure.storage,
  UpdateInstallOutcome.busy => UpdateFailure.busy,
  UpdateInstallOutcome.unsupported => UpdateFailure.unsupported,
  UpdateInstallOutcome.failed => UpdateFailure.installFailed,
};

enum UpdatePhase {
  idle,
  downloading,

  /// Gói đã kiểm là ứng dụng mang tên mới: nói rõ dữ liệu không tự sang, chờ người dùng xuất sao lưu rồi bấm cài.
  confirmNewApp,
  installing,

  /// Ứng dụng mang tên mới đã có trên máy: mở nó, rồi gỡ bản này.
  newAppInstalled,
  failed,
}

/// Máy trạng thái của modal (ADR-0004 mục 2.7): Cập nhật ngay ⇒ tải (%, Huỷ) ⇒ cài; lỗi ⇒ một câu + Thử lại + Tải thủ công.
///
/// Mỗi lần bấm (kể cả Thử lại) là một lượt mới với số lượt riêng: sự kiện/kết quả muộn của lượt cũ (vd. Android trả
/// `cancelled` cho lượt bị bỏ) không đè trạng thái lượt mới (rà #164, #175).
class UpdateFlow extends ChangeNotifier {
  final UpdateBackend backend;
  final UpdateChannel channel;

  /// Gọi ngay trước bước cài: hỏi khi đang gửi/nhận tệp, lưu màn hình để mở lại (trừ khi `newApp`). `false` ⇒ dừng, về trạng thái trước.
  final Future<bool> Function({required bool newApp}) beforeInstall;

  /// Android: chờ chừng này mới hiện Thử lại khi đang cài - sớm hơn thì lớp cài còn chép APK và chỉ trả "bận".
  final Duration retryInstallDelay;

  UpdateFlow({
    required this.backend,
    required this.channel,
    required this.beforeInstall,
    this.retryInstallDelay = const Duration(seconds: 10),
    this.onInstallAborted,
  });

  /// Bước cài trả lỗi/huỷ khi app vẫn đang chạy (dấu mở lại đã lưu trong [beforeInstall] không còn đúng).
  final Future<void> Function()? onInstallAborted;

  UpdatePhase _phase = UpdatePhase.idle;
  int _received = 0;
  int _total = 0;
  UpdateFailure? _failure;
  int _attempt = 0;
  StreamSubscription<RsUpdateEvent>? _sub;
  RsUpdateEvent_Ready? _ready;
  Timer? _retryTimer;
  bool _retryInstallAllowed = false;
  bool _newApp = false;
  bool _disposed = false;

  UpdatePhase get phase => _phase;
  int get received => _received;
  int get total => _total;
  UpdateFailure? get failure => _failure;

  /// Tỉ lệ đã tải (0..1), `null` khi chưa biết tổng.
  double? get fraction => _total > 0 ? (_received / _total).clamp(0.0, 1.0) : null;

  void _set(UpdatePhase phase, {UpdateFailure? failure}) {
    if (_disposed) {
      return;
    }
    _phase = phase;
    _failure = failure;
    notifyListeners();
  }

  /// Có nút Thử lại khi đang cài: Android chặn im lặng màn xác nhận khi app ở nền, lượt cài treo tới khi thử lại (rà #175).
  bool get canRetryInstall => _phase == UpdatePhase.installing && _retryInstallAllowed && _ready != null;

  /// Đang chuyển sang ứng dụng mang tên mới (đổi lời nhắc lúc cài).
  bool get installsNewApp => _newApp;

  /// Mở modal hoặc quay lại app: ứng dụng mang tên mới đã có trên máy (app này bị dừng giữa chừng, hoặc cài tay) ⇒ không tải lại.
  Future<void> detectNewApp() async {
    bool waiting() => _phase == UpdatePhase.idle || _phase == UpdatePhase.confirmNewApp || _phase == UpdatePhase.failed;
    if (channel == UpdateChannel.androidApk && waiting() && await _isNewAppInstalled() && waiting()) {
      // Bản mới bị gỡ sau đó thì tải lại từ đầu, không dùng gói có thể đã bị từ chối.
      _ready = null;
      _set(UpdatePhase.newAppInstalled);
    }
  }

  Future<bool> _isNewAppInstalled() async {
    try {
      return await backend.isNewAppInstalled();
    } catch (e) {
      _logger.warning('Could not look for the renamed app', e);
      return false;
    }
  }

  /// Không mở được (đã bị gỡ) ⇒ về trạng thái đầu để cài lại.
  Future<void> openNewApp() async {
    bool opened;
    try {
      opened = await backend.openNewApp();
    } catch (e) {
      _logger.warning('Could not open the renamed app', e);
      opened = false;
    }
    if (!opened && _phase == UpdatePhase.newAppInstalled) {
      _set(UpdatePhase.idle);
    }
  }

  Future<void> _inspect(int attempt, RsUpdateEvent_Ready ready) async {
    if (channel != UpdateChannel.androidApk) {
      _ready = ready;
      await _install(attempt, ready);
      return;
    }
    AndroidUpdateKind? kind;
    var failure = UpdateFailure.integrity;
    try {
      kind = await backend.inspect(ready);
    } catch (e) {
      _logger.warning('Could not inspect the update package', e);
      failure = UpdateFailure.installFailed;
    }
    if (attempt != _attempt) {
      return;
    }
    // Chỉ giữ gói sau khi biết loại: Huỷ lúc đang đọc gói rồi bấm lại không được bỏ qua bước xác nhận.
    _ready = kind == null ? null : ready;
    switch (kind) {
      case null:
        _set(UpdatePhase.failed, failure: failure);
      case AndroidUpdateKind.self:
        await _install(attempt, ready);
      case AndroidUpdateKind.successor:
        _newApp = true;
        _set(UpdatePhase.confirmNewApp);
    }
  }

  /// Cập nhật ngay / Cài bản mới / Thử lại.
  Future<void> start() async {
    if (_phase == UpdatePhase.newAppInstalled || _phase == UpdatePhase.downloading || _phase == UpdatePhase.installing && !canRetryInstall) {
      return;
    }
    final attempt = ++_attempt;
    await _sub?.cancel();
    // Trong lúc chờ, [detectNewApp] có thể đã thấy bản mới trên máy: không tải/cài thêm lần nữa.
    if (_disposed || attempt != _attempt || _phase == UpdatePhase.newAppInstalled) {
      return;
    }
    _sub = null;
    final ready = _ready;
    // Android huỷ/treo màn xác nhận: gói đã kiểm vẫn dùng được. Bị từ chối ở phép kiểm lần hai thì tải lại từ đầu.
    if (ready != null && channel == UpdateChannel.androidApk && _failure != UpdateFailure.integrity) {
      // Gói đã kiểm vẫn nằm trong thư mục đệm (lõi còn giữ handle): giao lại, không tải lại.
      unawaited(_install(attempt, ready));
      return;
    }
    _ready = null;
    _newApp = false;
    if (!channel.downloads) {
      unawaited(_install(attempt, null));
      return;
    }
    _received = 0;
    _total = 0;
    _set(UpdatePhase.downloading);
    _sub = backend.download().listen(
      (event) {
        if (attempt != _attempt) {
          return;
        }
        switch (event) {
          case RsUpdateEvent_Progress(:final received, :final total):
            _received = received.toInt();
            _total = total.toInt();
            _set(UpdatePhase.downloading);
          case RsUpdateEvent_Ready():
            unawaited(_inspect(attempt, event));
          case RsUpdateEvent_Failed(:final reason):
            if (reason == RsUpdateError.cancelled) {
              _set(UpdatePhase.idle);
            } else {
              _set(UpdatePhase.failed, failure: failureOf(reason));
            }
        }
      },
      onError: (Object e) {
        _logger.warning('Update download error', e);
        if (attempt == _attempt) {
          _set(UpdatePhase.failed, failure: UpdateFailure.network);
        }
      },
    );
  }

  Future<void> _install(int attempt, RsUpdateEvent_Ready? ready) async {
    _retryTimer?.cancel();
    _retryInstallAllowed = false;
    _set(UpdatePhase.installing);
    final go = await beforeInstall(newApp: _newApp);
    if (attempt != _attempt) {
      return;
    }
    if (!go) {
      _set(_newApp ? UpdatePhase.confirmNewApp : UpdatePhase.idle);
      return;
    }
    if (channel == UpdateChannel.androidApk) {
      _retryTimer = Timer(retryInstallDelay, () {
        if (_phase == UpdatePhase.installing) {
          _retryInstallAllowed = true;
          _set(UpdatePhase.installing);
        }
      });
    }
    final outcome = await backend.install(ready);
    if (attempt != _attempt) {
      return;
    }
    final failure = failureOfInstall(outcome);
    // App này vẫn chạy sau khi cài ứng dụng mang tên mới. Hệ điều hành có thể báo huỷ dù đã cài xong ⇒ hỏi lại máy.
    if (_newApp && (failure == null || await _isNewAppInstalled())) {
      if (attempt == _attempt) {
        _retryTimer?.cancel();
        _set(UpdatePhase.newAppInstalled);
      }
      return;
    }
    if (attempt != _attempt) {
      return;
    }
    if (failure != null) {
      await onInstallAborted?.call();
      _set(UpdatePhase.failed, failure: failure);
    }
    // started: Windows thoát app ngay sau đó; Android chờ hệ điều hành cài và dừng tiến trình - giữ "Đang cài".
  }

  /// Huỷ khi đang tải: về trạng thái đầu (lõi xoá tệp tạm).
  void cancel() {
    if (_phase != UpdatePhase.downloading) {
      return;
    }
    _attempt++;
    backend.cancel();
    unawaited(_sub?.cancel());
    _sub = null;
    _set(UpdatePhase.idle);
  }

  @override
  void dispose() {
    _disposed = true;
    _attempt++;
    _retryTimer?.cancel();
    unawaited(_sub?.cancel());
    backend.dispose();
    super.dispose();
  }
}

/// Backend thật: lõi Rust (`RsUpdater`) + trình cài của nền tảng.
class RustUpdateBackend implements UpdateBackend {
  final UpdateEnvironment env;
  final String latest;
  final String current;

  /// Windows: thoát app sau khi bộ cài/Scoop đã nhận việc (để bộ cài thay tệp và mở lại app).
  final Future<void> Function() exitApp;

  RustUpdateBackend({required this.env, required this.latest, required this.current, required this.exitApp});

  RsUpdater? _updater;
  RsCancellationToken? _token;

  @override
  Stream<RsUpdateEvent> download() {
    final target = env.target;
    final dir = env.cacheDir;
    if (target == null || dir == null) {
      return Stream.value(const RsUpdateEvent.failed(reason: RsUpdateError.unsupported));
    }
    // FRB không huỷ future Rust khi Dart chỉ bỏ Stream: mỗi lượt một token mới, rời/huỷ luôn `cancel()` (rà #164).
    _token?.cancel();
    final token = createCancellationToken();
    _token = token;
    final updater = _updater ??= createUpdater();
    return updater.fetch(dir: dir, platform: target.platform, arch: target.arch, latest: latest, current: current, cancelToken: token);
  }

  @override
  void cancel() => _token?.cancel();

  @override
  Future<UpdateInstallOutcome> install(RsUpdateEvent_Ready? ready) async {
    switch (env.channel) {
      case UpdateChannel.innoUser:
        final error = _updater?.installWindows();
        if (ready == null || error != null) {
          _logger.warning('Windows installer not started: $error');
          return error == RsUpdateError.unsupported ? UpdateInstallOutcome.unsupported : UpdateInstallOutcome.failed;
        }
        await exitApp();
        return UpdateInstallOutcome.started;
      case UpdateChannel.scoop:
        final error = runScoopUpdate();
        if (error != null) {
          return UpdateInstallOutcome.unsupported;
        }
        await exitApp();
        return UpdateInstallOutcome.started;
      case UpdateChannel.androidApk:
        if (ready == null) {
          return UpdateInstallOutcome.failed;
        }
        return switch (await installUpdateAndroid(path: ready.path, sha256: ready.sha256)) {
          AndroidInstallResult.installed => UpdateInstallOutcome.started,
          AndroidInstallResult.busy => UpdateInstallOutcome.busy,
          AndroidInstallResult.rejected => UpdateInstallOutcome.rejected,
          AndroidInstallResult.cancelled => UpdateInstallOutcome.cancelled,
          AndroidInstallResult.storage => UpdateInstallOutcome.storage,
          AndroidInstallResult.failed => UpdateInstallOutcome.failed,
        };
      case UpdateChannel.appStore:
      case UpdateChannel.manual:
        return UpdateInstallOutcome.unsupported;
    }
  }

  @override
  Future<AndroidUpdateKind?> inspect(RsUpdateEvent_Ready ready) => inspectUpdateAndroid(ready.path);

  @override
  Future<bool> isNewAppInstalled() => isSuccessorInstalledAndroid();

  @override
  Future<bool> openNewApp() => openSuccessorAndroid();

  @override
  void dispose() {
    _token?.cancel();
    _updater?.release();
  }
}
