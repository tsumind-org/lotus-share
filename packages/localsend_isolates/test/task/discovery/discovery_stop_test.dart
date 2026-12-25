// lotus-share: ứng dụng bị khoá thì khám phá thiết bị dừng hẳn, không gì bật lại được (APP_INTEGRITY.md 2.2.1).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:localsend_isolates/model/device_info_result.dart';
import 'package:localsend_isolates/model/dto/multicast_dto.dart';
import 'package:localsend_isolates/model/stored_security_context.dart';
import 'package:localsend_isolates/rust/api/discovery.dart';
import 'package:localsend_isolates/rust/frb_generated.dart';
import 'package:localsend_isolates/src/isolate/child/sync_provider.dart';
import 'package:localsend_isolates/src/task/discovery/discovery.dart';
import 'package:refena_flutter/refena_flutter.dart';

final _api = _Api();

void main() {
  setUpAll(() => RustLib.initMock(api: _api));

  late DiscoveryService service;

  setUp(() {
    _api.reset();
    service = RefenaContainer(
      overrides: [
        syncProvider.overrideWithNotifier((ref) => SyncService(initial: _syncState())),
      ],
    ).read(discoveryProvider);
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
  var failStart = false;

  void reset() {
    started.clear();
    startGate = null;
    failStart = false;
  }

  Future<RsDiscovery> _start() async {
    await startGate?.future;
    if (failStart) {
      throw StateError('không mở được cổng');
    }
    final discovery = _Discovery();
    started.add(discovery);
    return discovery;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      invocation.memberName == #crateApiDiscoveryStartDiscovery ? _start() : super.noSuchMethod(invocation);
}

class _Discovery implements RsDiscovery {
  final calls = <String>[];
  final _devices = StreamController<RsStoredDevice>();
  bool get stopped => _devices.isClosed;

  @override
  Future<String?> multicastError() async => null;

  @override
  Future<void> announce() async => calls.add('announce');

  @override
  Stream<RsStoredDevice> listen() => _devices.stream;

  @override
  Future<void> stop() async => unawaited(_devices.close());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
