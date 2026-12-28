// Màn hỏi nhận, màn truyền tệp và bảng dưới ở màn 4,7 inch (iPhone 8) với cỡ chữ trợ năng lớn: không tràn, nút còn trong màn.
import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/config/theme.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/persistence/color_mode.dart';
import 'package:localsend_app/model/state/send/send_session_state.dart';
import 'package:localsend_app/model/state/send/sending_file.dart';
import 'package:localsend_app/model/state/server/receive_session_state.dart';
import 'package:localsend_app/model/state/server/server_state.dart';
import 'package:localsend_app/model/state/settings_state.dart';
import 'package:localsend_app/pages/progress_page.dart';
import 'package:localsend_app/pages/receive_page.dart';
import 'package:localsend_app/provider/network/send_provider.dart';
import 'package:localsend_app/provider/network/server/server_provider.dart';
import 'package:localsend_app/provider/selection/selected_receiving_files_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_app/widget/dialogs/local_network_dialog.dart';
import 'package:localsend_app/widget/fill_or_scroll.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:localsend_isolates/model/dto/file_dto.dart';
import 'package:localsend_isolates/model/file_type.dart';
import 'package:localsend_isolates/model/session_status.dart';
import 'package:refena_flutter/addons.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';

import '../mocks.mocks.dart';

class _Settings extends Fake implements SettingsState {
  @override
  ColorMode get colorMode => ColorMode.lotus;

  @override
  bool get autoFinish => false;
}

class _SettingsService extends SettingsService {
  _SettingsService(super.persistence);

  @override
  SettingsState init() => _Settings();
}

class _Selected extends SelectedReceivingFilesNotifier {
  @override
  Map<String, String> init() => {'1': 'a.txt'};
}

const _file = FileDto(id: '1', fileName: 'gui-di.txt', size: 1, fileType: FileType.text, hash: null, preview: null, metadata: null);

class _Server extends ServerService {
  var closed = 0;

  void newSession(String id) => state = state!.copyWith(session: state!.session!.copyWith(sessionId: id));

  @override
  ServerState? init() => const ServerState(
    alias: 'x',
    port: 53420,
    https: true,
    web: null,
    session: ReceiveSessionState(
      sessionId: 'nhan',
      status: SessionStatus.waiting,
      sender: _sender,
      senderAlias: 'x',
      files: {},
      startTime: null,
      endTime: null,
      destinationDirectory: '/x',
      cacheDirectory: '/x',
      saveToGallery: false,
      createdDirectories: {},
    ),
  );

  @override
  void closeSession() => closed++;

  @override
  void cancelSession() => closed++;
}

class _Send extends SendNotifier {
  final closed = <String>[];

  @override
  Map<String, SendSessionState> init() => {
    'gui': const SendSessionState(
      sessionId: 'gui',
      remoteSessionId: null,
      background: false,
      status: SessionStatus.finished,
      target: _sender,
      files: {
        '1': SendingFile(file: _file, token: null, thumbnail: null, asset: null, path: null, bytes: null, errorMessage: null),
      },
      hashedFileCount: 1,
      startTime: null,
      endTime: null,
      sendingTasks: [],
      errorMessage: null,
    ),
  };

  @override
  void closeSession(String sessionId) => closed.add(sessionId);
}

const _sender = Device(
  signalingId: null,
  ip: '192.168.1.2',
  version: '2.0',
  port: 53420,
  https: true,
  fingerprint: 'x',
  alias: 'Chuối Dễ Thương Nhỏ Xinh',
  deviceModel: 'Windows',
  deviceType: DeviceType.desktop,
  download: false,
  channels: [],
);

void main() {
  for (final scale in [1.0, 2.0, 3.0]) {
    for (final message in [null, 'Xem https://example.com/ nhé']) {
      testWidgets('hỏi nhận ${message == null ? 'tệp' : 'tin nhắn'}, cỡ chữ x$scale', (tester) async {
        tester.view.physicalSize = const Size(375, 667);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.vi));
        final vm = ViewProvider(
          (ref) => ReceivePageVm(
            status: SessionStatus.waiting,
            sender: _sender,
            senderName: _sender.alias,
            showSenderInfo: true,
            files: [const FileDto(id: '1', fileName: 'a.txt', size: 1, fileType: FileType.text, hash: null, preview: null, metadata: null)],
            message: message,
            onAccept: () {},
            onDecline: () {},
            onClose: () {},
          ),
        );
        await tester.pumpWidget(
          RefenaScope(
            overrides: [
              settingsProvider.overrideWithNotifier((ref) => _SettingsService(MockPersistenceService())),
              selectedReceivingFilesProvider.overrideWithNotifier((ref) => _Selected()),
            ],
            child: TranslationProvider(
              child: MaterialApp(
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: ReceivePage(vm),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        for (final label in message == null ? [t.general.accept, t.general.decline] : [t.general.close]) {
          final r = tester.getRect(find.text(label));
          expect(r.left >= 0 && r.right <= 375 && r.bottom <= 667, isTrue, reason: '$label: $r');
        }
      });
    }
  }

  // Màn gửi đã xong còn mở, trong lúc đó máy khác xin gửi tới: máy chủ có một phiên nhận khác.
  for (final scale in [1.0, 2.0, 3.0]) {
    testWidgets('màn gửi xong, có phiên nhận của máy khác, cỡ chữ x$scale ⇒ vẫn là màn gửi, không đóng nhầm phiên nhận', (tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.vi));
      final server = _Server();
      final send = _Send();
      final container = RefenaContainer(
        overrides: [
          settingsProvider.overrideWithNotifier((ref) => _SettingsService(MockPersistenceService())),
          serverProvider.overrideWithNotifier((ref) => server),
          sendProvider.overrideWithNotifier((ref) => send),
        ],
      );
      Routerino.navigatorKey = container.read(navigationProvider).key;
      await tester.pumpWidget(
        RefenaScope.withContainer(
          container: container,
          child: TranslationProvider(
            child: MaterialApp(
              theme: getTheme(ColorMode.lotus, Colors.purple, Brightness.light, null),
              navigatorKey: Routerino.navigatorKey,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: const Scaffold(body: Text('trang chủ')),
            ),
          ),
        ),
      );
      unawaited(
        Routerino.context.pushImmediately(() => const ProgressPage(showAppBar: false, closeSessionOnClose: true, sessionId: 'gui')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(t.progressPage.titleSending), findsOneWidget);
      expect(find.text('gui-di.txt'), findsOneWidget);
      final done = find.widgetWithText(TextButton, t.general.done);
      final r = tester.getRect(done);
      expect(r.left >= 0 && r.right <= 375 && r.bottom <= 667, isTrue, reason: '$r');
      await tester.tap(done);
      await tester.pumpAndSettle();
      expect(find.text('trang chủ'), findsOneWidget);
      expect(send.closed, ['gui']);
      expect(server.closed, 0);
    });

    testWidgets('bảng báo thiếu quyền mạng, cỡ chữ x$scale ⇒ cuộn tới được nút', (tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.vi));
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            navigatorKey: Routerino.navigatorKey,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const Scaffold(body: Text('trang chủ')),
          ),
        ),
      );
      unawaited(Routerino.context.pushBottomSheet(() => const LocalNetworkDialog()));
      await tester.pumpAndSettle();
      debugDefaultTargetPlatformOverride = null;
      expect(tester.takeException(), isNull);
      expect(find.text(t.lotus.localNetworkIos.denied), findsOneWidget);
      await tester.ensureVisible(find.text(t.general.close));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.general.close));
      await tester.pumpAndSettle();
      expect(find.byType(LocalNetworkDialog), findsNothing);
    });
  }

  // Màn nhận cũ (tắt tự hoàn thành) còn mở thì yêu cầu mới tới: phiên đổi và màn mới được đẩy lên trước khi vẽ khung hình nào
  // (app ở nền). Màn cũ MUST NOT gỡ màn mới: gỡ màn hỏi nhận là tự từ chối người gửi.
  testWidgets('yêu cầu mới tới khi màn nhận cũ còn mở ⇒ chỉ màn cũ biến mất', (tester) async {
    await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.vi));
    final server = _Server();
    final container = RefenaContainer(
      overrides: [
        settingsProvider.overrideWithNotifier((ref) => _SettingsService(MockPersistenceService())),
        serverProvider.overrideWithNotifier((ref) => server),
        sendProvider.overrideWithNotifier((ref) => _Send()),
        selectedReceivingFilesProvider.overrideWithNotifier((ref) => _Selected()),
      ],
    );
    Routerino.navigatorKey = container.read(navigationProvider).key;
    await tester.pumpWidget(
      RefenaScope.withContainer(
        container: container,
        child: TranslationProvider(
          child: MaterialApp(
            theme: getTheme(ColorMode.lotus, Colors.purple, Brightness.light, null),
            navigatorKey: Routerino.navigatorKey,
            home: const Scaffold(body: Text('trang chủ')),
          ),
        ),
      ),
    );
    unawaited(Routerino.context.pushImmediately(() => const ProgressPage(showAppBar: false, closeSessionOnClose: true, sessionId: 'nhan')));
    await tester.pumpAndSettle();
    expect(find.byType(ProgressPage), findsOneWidget);

    var declined = 0;
    server.newSession('moi');
    final vm = ViewProvider(
      (ref) => ReceivePageVm(
        status: SessionStatus.waiting,
        sender: _sender,
        senderName: _sender.alias,
        showSenderInfo: true,
        files: const [_file],
        message: null,
        onAccept: () {},
        onDecline: () => declined++,
        onClose: () {},
      ),
    );
    unawaited(Routerino.context.pushImmediately(() => ReceivePage(vm)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(declined, 0);
    expect(find.byType(ReceivePage), findsOneWidget);
    expect(find.byType(ProgressPage, skipOffstage: false), findsNothing);

    // Lưu nhanh: màn mới là màn truyền tệp của phiên mới.
    server.newSession('moi-2');
    unawaited(Routerino.context.pushImmediately(() => const ProgressPage(showAppBar: false, closeSessionOnClose: true, sessionId: 'moi-2')));
    await tester.pumpAndSettle();
    server.newSession('moi-3');
    unawaited(Routerino.context.pushImmediately(() => const ProgressPage(showAppBar: false, closeSessionOnClose: true, sessionId: 'moi-3')));
    await tester.pumpAndSettle();
    expect(tester.widgetList<ProgressPage>(find.byType(ProgressPage, skipOffstage: false)).map((p) => p.sessionId), ['moi-3']);
    expect(declined, 0);
  });

  testWidgets('FillOrScroll: đủ chỗ thì dàn đều hết chiều cao, thiếu chỗ thì cuộn', (tester) async {
    Future<void> pump(double height) => tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            height: 300,
            child: FillOrScroll(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(key: const Key('tren'), height: height, width: 10),
                  SizedBox(key: const Key('duoi'), height: height, width: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await pump(100);
    final khung = tester.getRect(find.byType(FillOrScroll));
    expect(tester.getRect(find.byKey(const Key('tren'))).top, khung.top);
    expect(tester.getRect(find.byKey(const Key('duoi'))).bottom, khung.bottom);
    await pump(200);
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byKey(const Key('duoi'))).bottom, khung.top + 400);
  });
}
