// lotus-share: vòng đời khám phá thiết bị - lượt quét chờ khởi động xong; ứng dụng bị khoá thì khám phá thiết bị dừng hẳn, không gì bật lại được (APP_INTEGRITY.md 2.2.1).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:localsend_isolates/model/device_info_result.dart';
import 'package:localsend_isolates/model/dto/multicast_dto.dart';
import 'package:localsend_isolates/model/stored_security_context.dart';
import 'package:localsend_isolates/rust/api/discovery.dart';
import 'package:localsend_isolates/rust/api/model.dart' as rust_model;
import 'package:localsend_isolates/rust/frb_generated.dart';
import 'package:localsend_isolates/src/isolate/child/sync_provider.dart';
import 'package:localsend_isolates/src/task/discovery/discovery.dart';
import 'package:refena_flutter/refena_flutter.dart';

final _api = _Api();

void main() {
  setUpAll(() => RustLib.initMock(api: _api));

  late RefenaContainer container;
  late DiscoveryService service;

  setUp(() {
    _api.reset();
    container = RefenaContainer(
      overrides: [
        syncProvider.overrideWithNotifier((ref) => SyncService(initial: _syncState())),
      ],
    );
    service = container.read(discoveryProvider);
  });

  test('đang chạy thì dừng: đóng cổng, kết thúc luồng thiết bị', () async {
    final done = service.startListener().drain<void>();
    await pumpEventQueue();
    expect(_api.started, hasLength(1));

    await service.stopListener();
    await done;
    expect(_api.started.single.stopped, isTrue);
  });

  test('đã dừng thì đổi mạng, quay lại từ nền, quét, thông báo đều không chạy', () async {
    unawaited(service.startListener().drain<void>());
    await pumpEventQueue();
    await service.stopListener();

    service.restartListener();
    await service.sendAnnouncement();
    await service.scanSubnet(networkInterface: '192.168.1.5', port: 53420, https: true);
    await service.discoverStaged(favorites: [], networkInterfaces: ['192.168.1.5'], port: 53420, https: true, grace: Duration.zero);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(_api.started, hasLength(1));
    expect(_api.started.single.calls, ['announce'], reason: 'chỉ có thông báo lúc khởi động');
  });

  test('khoá trước khi bắt đầu nghe ⇒ không mở cổng', () async {
    await service.stopListener();
    expect(await service.startListener().isEmpty, isTrue);
    expect(_api.started, isEmpty);
  });

  test('khoá trong lúc đang khởi động ⇒ bản vừa mở được đóng ngay', () async {
    final gate = _api.startGate = Completer<void>();
    final done = service.startListener().drain<void>();
    await pumpEventQueue();
    await service.stopListener();
    gate.complete();
    await done;
    expect(_api.started.single.stopped, isTrue);
    expect(_api.started.single.calls, isEmpty);
  });

  test('khoá khi lượt khởi động trước bị lỗi ⇒ không thử lại', () async {
    _api.failStart = true;
    final done = service.startListener().drain<void>();
    await pumpEventQueue();
    _api.failStart = false;
    await service.stopListener();
    await done;
    expect(_api.started, isEmpty);
  });

  test('khởi động lại bình thường vẫn chạy khi chưa khoá', () async {
    unawaited(service.startListener().drain<void>());
    await pumpEventQueue();
    service.restartListener();
    await pumpEventQueue();
    expect(_api.started, hasLength(2));
    await service.stopListener();
  });

  Future<void> scan() => service.discoverStaged(favorites: [], networkInterfaces: ['192.168.1.5'], port: 53420, https: true, grace: Duration.zero);

  test('quét khi khám phá chưa khởi động xong ⇒ chờ rồi quét, không bỏ qua', () async {
    final gate = _api.startGate = Completer<void>();
    final staged = scan();
    final subnet = service.scanSubnet(networkInterface: '192.168.1.5', port: 53420, https: true);
    unawaited(service.startListener().drain<void>());
    await pumpEventQueue();
    expect(_api.started, isEmpty);
    gate.complete();
    await Future.wait([staged, subnet]);
    expect(_api.started.single.calls, containsAll(['staged', 'subnet']));
    await service.stopListener();
  });

  test('quét ngay sau khi đổi mạng ⇒ chạy trên bản mới, không trên bản đang đóng', () async {
    unawaited(service.startListener().drain<void>());
    await pumpEventQueue();
    service.restartListener();
    await scan();
    expect(_api.started.first.calls, isNot(contains('staged')));
    expect(_api.started.last.calls, contains('staged'));
    await service.stopListener();
  });

  test('khoá trong lúc lượt quét đang chờ ⇒ lượt quét kết thúc, không chạy', () async {
    final staged = scan();
    await service.stopListener();
    await staged;
    expect(_api.started, isEmpty);
  });

  void sync(SyncState Function(SyncState) update) =>
      container.redux(syncProvider).dispatch(UpdateSyncStateAction(update(container.read(syncProvider))));

  Future<void> stopThenStart(SyncState Function(SyncState) change) async {
    unawaited(service.startListener().drain<void>());
    await pumpEventQueue();
    sync((s) => s.copyWith(serverRunning: false));
    sync(change);
    await pumpEventQueue();
    expect(_api.started, hasLength(1), reason: 'máy chủ còn dừng thì chưa áp dụng');
    sync((s) => s.copyWith(serverRunning: true));
    await pumpEventQueue();
  }

  test('dừng máy chủ, đổi tên và cổng, bắt đầu lại ⇒ quảng bá tên và cổng mới', () async {
    await stopThenStart((s) => s.copyWith(alias: 'tên mới', port: 53677));
    expect(_api.started, hasLength(2));
    expect(_api.started.first.stopped, isTrue);
    expect(_api.started.last.args[#alias], 'tên mới');
    expect(_api.started.last.args[#port], 53677);
    await service.stopListener();
  });

  test('dừng máy chủ, chặn một mạng, bắt đầu lại ⇒ áp dụng danh sách mới', () async {
    await stopThenStart((s) => s.copyWith(networkBlacklist: ['192.168.1.*']));
    expect(_api.started.last.args[#networkBlacklist], ['192.168.1.*']);
    await service.stopListener();
  });

  test('dừng máy chủ, đổi loại máy, bắt đầu lại ⇒ quảng bá loại máy mới', () async {
    await stopThenStart(
      (s) => s.copyWith(
        deviceInfo: DeviceInfoResult(deviceType: DeviceType.server, deviceModel: 'X', androidSdkInt: null),
      ),
    );
    expect(_api.started.last.args[#deviceModel], 'X');
    await service.stopListener();
  });

  test('cấu hình sai làm khởi động lỗi, sửa đúng rồi bắt đầu lại ⇒ khám phá chạy lại', () async {
    await stopThenStart((s) => s);
    sync((s) => s.copyWith(serverRunning: false));
    _api.failStart = true;
    sync((s) => s.copyWith(multicastGroup: 'sai', serverRunning: true));
    await pumpEventQueue();
    expect(_api.started, hasLength(1));
    _api.failStart = false;
    sync((s) => s.copyWith(serverRunning: false));
    sync((s) => s.copyWith(multicastGroup: '224.0.0.169', serverRunning: true));
    await pumpEventQueue();
    expect(_api.started, hasLength(2));
    expect(_api.started.last.args[#group], '224.0.0.169');
    expect(_api.started.last.stopped, isFalse);
    await service.stopListener();
  });

  test('đổi cấu hình trong lúc khám phá đang khởi động ⇒ khởi động lại với cấu hình mới', () async {
    final gate = _api.startGate = Completer<void>();
    unawaited(service.startListener().drain<void>());
    await pumpEventQueue();
    sync((s) => s.copyWith(serverRunning: false));
    sync((s) => s.copyWith(alias: 'tên mới', serverRunning: true));
    gate.complete();
    await pumpEventQueue();
    expect(_api.started, hasLength(2));
    expect(_api.started.first.stopped, isTrue);
    expect(_api.started.first.calls, isEmpty);
    expect(_api.started.last.args[#alias], 'tên mới');
    expect(_api.started.last.stopped, isFalse);
    await service.stopListener();
  });

  test('máy chủ bật lên trong lúc khám phá đang khởi động ⇒ vẫn trả lời thông báo', () async {
    sync((s) => s.copyWith(serverRunning: false));
    final gate = _api.answerGate = Completer<void>();
    unawaited(service.startListener().drain<void>());
    await pumpEventQueue();
    sync((s) => s.copyWith(serverRunning: true));
    gate.complete();
    await pumpEventQueue();
    expect(_api.started.single.answering, isTrue);
    sync((s) => s.copyWith(serverRunning: false));
    await pumpEventQueue();
    expect(_api.started.single.answering, isFalse);
    await service.stopListener();
  });

  test('dừng rồi bắt đầu lại mà không đổi gì ⇒ giữ nguyên bản đang chạy', () async {
    await stopThenStart((s) => s);
    expect(_api.started, hasLength(1));
    expect(_api.started.single.stopped, isFalse);
    await service.stopListener();
  });

  test('khám phá không khởi động được ⇒ lượt quét bỏ cuộc sau hạn chờ', () async {
    container = RefenaContainer(
      overrides: [syncProvider.overrideWithNotifier((ref) => SyncService(initial: _syncState()))],
    );
    service = DiscoveryService(container, readyTimeout: const Duration(milliseconds: 20));
    await scan();
    expect(_api.started, isEmpty);
  });
}

SyncState _syncState() => SyncState(
  rootIsolateToken: Object(),
  securityContext: const StoredSecurityContext(privateKey: '', publicKey: '', certificate: '', certificateHash: 'aa'),
  deviceInfo: DeviceInfoResult(deviceType: DeviceType.desktop, deviceModel: null, androidSdkInt: null),
  alias: 'máy thử',
  port: 53420,
  networkWhitelist: null,
  networkBlacklist: null,
  protocol: ProtocolType.https,
  multicastGroup: '224.0.0.168',
  discoveryTimeout: 500,
  serverRunning: true,
  download: false,
);

class _Api implements RustLibApi {
  final started = <_Discovery>[];
  Completer<void>? startGate;
  Completer<void>? answerGate;
  var failStart = false;

  void reset() {
    started.clear();
    startGate = null;
    answerGate = null;
    failStart = false;
  }

  Future<RsDiscovery> _start(Map<Symbol, dynamic> args) async {
    await startGate?.future;
    if (failStart) {
      throw StateError('không mở được cổng');
    }
    final discovery = _Discovery(args);
    started.add(discovery);
    return discovery;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      invocation.memberName == #crateApiDiscoveryStartDiscovery ? _start(invocation.namedArguments) : super.noSuchMethod(invocation);
}

class _Discovery implements RsDiscovery {
  _Discovery(this.args);

  final Map<Symbol, dynamic> args;
  final calls = <String>[];
  var answering = true;
  final _devices = StreamController<RsStoredDevice>();
  bool get stopped => _devices.isClosed;

  @override
  Future<String?> multicastError() async => null;

  @override
  Future<void> announce() async => calls.add('announce');

  @override
  Future<void> setAnswerAnnouncements({required bool answer}) async {
    await _api.answerGate?.future;
    answering = answer;
  }

  @override
  Future<void> discoverStaged({
    required List<RsDeviceChannel> channels,
    required List<String> interfaceIps,
    required int port,
    required rust_model.ProtocolType protocol,
    required BigInt graceMs,
  }) async => calls.add('staged');

  @override
  Future<void> scanSubnet({required String interfaceIp, required int port, required rust_model.ProtocolType protocol}) async => calls.add('subnet');

  @override
  Stream<RsStoredDevice> listen() => _devices.stream;

  @override
  Future<void> stop() async => unawaited(_devices.close());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
