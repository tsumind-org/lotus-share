// lotus-share: khoá ứng dụng phải dừng cả việc chạy ngoài lớp phủ (APP_INTEGRITY.md 2.2.1). Phần khám phá thiết bị ở isolate:
// `packages/localsend_isolates/test/task/discovery/discovery_lifecycle_test.dart`.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/model/cross_file.dart';
import 'package:localsend_app/model/state/send/send_session_state.dart';
import 'package:localsend_app/model/state/server/server_state.dart';
import 'package:localsend_app/provider/app_lock_provider.dart';
import 'package:localsend_app/provider/network/scan_facade.dart';
import 'package:localsend_app/provider/network/send_provider.dart';
import 'package:localsend_app/provider/network/server/server_provider.dart';
import 'package:localsend_app/provider/selection/selected_sending_files_provider.dart';
import 'package:localsend_app/util/app_lock.dart';
import 'package:localsend_app/util/native/channel/android_channel.dart';
import 'package:localsend_isolates/isolate.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:localsend_isolates/model/device_info_result.dart';
import 'package:localsend_isolates/model/dto/multicast_dto.dart';
import 'package:localsend_isolates/model/file_type.dart';
import 'package:localsend_isolates/model/session_status.dart';
import 'package:localsend_isolates/model/stored_security_context.dart';
import 'package:refena_flutter/refena_flutter.dart';

void main() {
  late RefenaHistoryObserver history;
  late RefenaContainer container;

  RefenaContainer create({ServerService Function()? server, Map<String, SendSessionState> sessions = const {}}) {
    history = RefenaHistoryObserver.only(actionDispatched: true);
    return RefenaContainer(
      observers: [history],
      overrides: [
        parentIsolateProvider.overrideWithNotifier(
          (_) => IsolateController(initialState: ParentIsolateState.initial(_syncState())),
        ),
        serverProvider.overrideWithNotifier((_) => (server ?? _Server.new)()),
        sendProvider.overrideWithNotifier((_) => _Send(sessions)),
      ],
    );
  }

  setUp(() => container = create());

  List<CrossFile> selection() => container.read(selectedSendingFilesProvider);
  Iterable<Type> dispatched() => history.history.whereType<ActionDispatchedEvent>().map((e) => e.action.runtimeType);

  test('khoá: dừng máy chủ và khám phá thiết bị; phần này lỗi không giữ phần kia', () async {
    // Không có isolate nên lệnh dừng khám phá ném lỗi: lockApp vẫn phải xong.
    await lockApp(container);
    expect(container.read(appLockProvider), isTrue);
    expect((container.notifier(serverProvider) as _Server).locked, isTrue);
    expect(dispatched(), contains(IsolateDiscoveryStopAction));
  });

  test('máy chủ không chịu dừng ⇒ vẫn trả về để modal hiện', () async {
    container = create(server: () => _Server(hangs: true));
    await lockApp(container, timeout: const Duration(milliseconds: 20));
    expect(container.read(appLockProvider), isTrue);
  });

  test('phiên gửi đang chờ chấp nhận hoặc bị kẹt thì huỷ, phiên đã xong giữ nguyên', () async {
    container = create(
      sessions: {
        for (final s in [SessionStatus.waiting, SessionStatus.sending, SessionStatus.finished]) s.name: _session(s),
      },
    );
    await lockApp(container);
    expect(container.read(sendProvider).keys, [SessionStatus.finished.name]);
  });

  test('đã khoá thì không gửi phiên mới', () async {
    await lockApp(container);
    await container.notifier(sendProvider).startSession(target: Device.empty, files: const [], background: true);
    expect(container.read(sendProvider), isEmpty);
  });

  test('đã khoá: đổi mạng không quét, không bật lại khám phá', () async {
    await lockApp(container);
    history.clear();
    await container.global.dispatchAsync(NetworkChangedAction(localIps: const ['10.0.0.7']));
    await container.global.dispatchAsync(StartSmartScan());
    await container.global.dispatchAsync(StartLegacySubnetScan(subnets: const ['10.0.0.7']));
    expect(dispatched().where((t) => '$t'.startsWith('Isolate')), isEmpty);
  });

  group('danh sách gửi khi khoá', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('lotus-khoa-'));
    tearDown(() => tmp.deleteSync(recursive: true));

    test('mọi lối thêm tệp bị bỏ qua, mục đã chọn còn nguyên', () async {
      final service = container.redux(selectedSendingFilesProvider);
      service.dispatch(AddMessageAction(message: 'chọn từ trước'));
      final before = selection();
      expect(before, hasLength(1));
      final file = File('${tmp.path}/a.txt')..writeAsStringSync('a');

      container.notifier(appLockProvider).lock();
      service.dispatch(AddMessageAction(message: 'mới'));
      service.dispatch(UpdateMessageAction(message: 'sửa', index: 0));
      service.dispatch(AddBinaryAction(bytes: Uint8List(1), fileType: FileType.image, fileName: 'a.png'));
      await service.dispatchAsync(AddFilesAction(files: [file], converter: _convert));
      await service.dispatchAsync(AddDirectoryAction(tmp.path));
      await service.dispatchAsync(
        AddAndroidDirectoryAction(
          PickDirectoryResult(
            directoryUri: 'content://com.android.externalstorage.documents/tree/primary%3AThu',
            files: [FileInfo(name: 'a.txt', size: 1, uri: _androidFile, lastModified: null)],
          ),
        ),
      );
      final added = await service.dispatchAsyncTakeResult(
        LoadSelectionFromArgsAction([
          file.path,
          '--text',
          'x',
          '--share',
          jsonEncode({'content': 'y'}),
        ], fileConverter: _convert),
      );
      expect(added, isFalse, reason: 'không chuyển sang tab Gửi');
      expect(selection(), before);
    });

    test('bộ chọn tệp mở từ trước, chọn xong sau khi khoá ⇒ bỏ kết quả', () async {
      final service = container.redux(selectedSendingFilesProvider);
      final reading = Completer<void>();
      final file = File('${tmp.path}/a.txt')..writeAsStringSync('a');
      final adding = service.dispatchAsyncTakeResult(
        LoadSelectionFromArgsAction(
          [file.path],
          fileConverter: (f) async {
            await reading.future;
            return _convert(f);
          },
        ),
      );
      await pumpEventQueue();
      container.notifier(appLockProvider).lock();
      reading.complete();
      expect(await adding, isFalse);
      expect(selection(), isEmpty);
    });

    test('chưa khoá thì vẫn thêm được', () async {
      final service = container.redux(selectedSendingFilesProvider);
      final file = File('${tmp.path}/a.txt')..writeAsStringSync('a');
      await service.dispatchAsync(AddFilesAction(files: [file], converter: _convert));
      service.dispatch(AddMessageAction(message: 'x'));
      expect(selection(), hasLength(2));
    });
  });
}

const _androidFile = 'content://com.android.externalstorage.documents/tree/primary%3AThu/document/primary%3AThu%2Fa.txt';

Future<CrossFile> _convert(File file) async => CrossFile(
  name: file.uri.pathSegments.last,
  fileType: FileType.other,
  size: await file.length(),
  thumbnail: null,
  asset: null,
  path: file.path,
  bytes: null,
  lastModified: null,
  lastAccessed: null,
);

class _Server extends ServerService {
  final bool hangs;
  var locked = false;

  _Server({this.hangs = false});

  @override
  ServerState? init() => null;

  @override
  Future<void> lock() async {
    locked = true;
    if (hangs) {
      await Completer<void>().future;
    }
  }
}

class _Send extends SendNotifier {
  final Map<String, SendSessionState> sessions;

  _Send(this.sessions);

  @override
  Map<String, SendSessionState> init() => sessions;
}

SendSessionState _session(SessionStatus status) => SendSessionState(
  sessionId: status.name,
  remoteSessionId: null,
  background: true,
  status: status,
  target: Device.empty,
  files: const {},
  hashedFileCount: 0,
  startTime: null,
  endTime: null,
  sendingTasks: const [],
  errorMessage: null,
);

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
