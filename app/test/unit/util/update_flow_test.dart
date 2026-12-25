// lotus-share (CN2, ADR-0004 mục 2.7, APP_INTEGRITY.md 2.7): modal cập nhật một chạm - tiến trình %, Hủy, Thử lại, Tải thủ công,
// lượt cũ không đè lượt mới (rà #164, #175). Backend giả thay lõi Rust + trình cài.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/util/native/android_installer.dart';
import 'package:localsend_app/util/update_channel.dart';
import 'package:localsend_app/util/update_flow.dart';
import 'package:localsend_app/widget/dialogs/update_dialog.dart';
import 'package:localsend_isolates/rust/api/update.dart';

class _FakeBackend implements UpdateBackend {
  final downloads = <StreamController<RsUpdateEvent>>[];
  final installs = <RsUpdateEvent_Ready?>[];
  var cancelled = 0;
  var disposed = false;
  Completer<UpdateInstallOutcome> installResult = Completer();
  FutureOr<AndroidUpdateKind?> Function() kind = () => AndroidUpdateKind.self;
  var newAppInstalled = false;
  var opened = 0;

  StreamController<RsUpdateEvent> get last => downloads.last;

  @override
  Stream<RsUpdateEvent> download() {
    final c = StreamController<RsUpdateEvent>();
    downloads.add(c);
    return c.stream;
  }

  @override
  void cancel() => cancelled++;

  @override
  Future<UpdateInstallOutcome> install(RsUpdateEvent_Ready? ready) {
    installs.add(ready);
    return installResult.future;
  }

  @override
  Future<AndroidUpdateKind?> inspect(RsUpdateEvent_Ready ready) async => kind();

  @override
  Future<bool> isNewAppInstalled() async => newAppInstalled;

  @override
  Future<bool> openNewApp() async {
    opened++;
    return newAppInstalled;
  }

  @override
  void dispose() => disposed = true;
}

const _ready =
    RsUpdateEvent.ready(path: '/c/update/lotus-share_26.12.1501_android-arm64.apk', version: '26.12.1501', sha256: 'ab') as RsUpdateEvent_Ready;

RsUpdateEvent _progress(int r, int t) => RsUpdateEvent.progress(received: BigInt.from(r), total: BigInt.from(t));

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late _FakeBackend backend;
  var allow = true;
  var asked = 0;
  bool? askedNewApp;

  UpdateFlow flowFor(UpdateChannel channel) => UpdateFlow(
    backend: backend,
    channel: channel,
    retryInstallDelay: Duration.zero,
    beforeInstall: ({required newApp}) async {
      asked++;
      askedNewApp = newApp;
      return allow;
    },
  );

  setUp(() {
    backend = _FakeBackend();
    allow = true;
    asked = 0;
  });

  group('UpdateFlow', () {
    test('(a) tải có tiến trình ⇒ gói đã kiểm ⇒ hỏi trước khi cài ⇒ giao trình cài', () async {
      final flow = flowFor(UpdateChannel.innoUser);
      await flow.start();
      expect(flow.phase, UpdatePhase.downloading);
      backend.last.add(_progress(25, 100));
      await _settle();
      expect(flow.fraction, 0.25);
      backend.last.add(_ready);
      await _settle();
      expect(asked, 1);
      expect(backend.installs, [_ready]);
      expect(flow.phase, UpdatePhase.installing);
      backend.installResult.complete(UpdateInstallOutcome.started);
      await _settle();
      expect(flow.phase, UpdatePhase.installing);
    });

    test('(b)(c) gói sai chữ ký/băm ⇒ một câu lỗi, không cài', () async {
      for (final e in [RsUpdateError.badSignature, RsUpdateError.hashMismatch, RsUpdateError.tooLarge, RsUpdateError.mismatch]) {
        final flow = flowFor(UpdateChannel.innoUser);
        await flow.start();
        backend.last.add(RsUpdateEvent.failed(reason: e));
        await _settle();
        expect(flow.phase, UpdatePhase.failed);
        expect(flow.failure, UpdateFailure.integrity);
      }
      expect(backend.installs, isEmpty);
    });

    test('(d) không có bản mới hơn ⇒ báo, không cài', () async {
      final flow = flowFor(UpdateChannel.androidApk);
      await flow.start();
      backend.last.add(const RsUpdateEvent.failed(reason: RsUpdateError.notNewer));
      await _settle();
      expect(flow.failure, UpdateFailure.notNewer);
      expect(backend.installs, isEmpty);
    });

    test('(e) Hủy khi đang tải ⇒ về trạng thái đầu, lõi được báo huỷ, sự kiện muộn bị bỏ', () async {
      final flow = flowFor(UpdateChannel.innoUser);
      await flow.start();
      final first = backend.last;
      flow.cancel();
      expect(backend.cancelled, 1);
      expect(flow.phase, UpdatePhase.idle);
      first.add(_ready);
      await _settle();
      expect(backend.installs, isEmpty);
      expect(flow.phase, UpdatePhase.idle);
    });

    test('lỗi mạng ⇒ Thử lại mở lượt tải mới; kết quả lượt cũ không đè lượt mới', () async {
      final flow = flowFor(UpdateChannel.innoUser);
      await flow.start();
      final first = backend.last;
      first.add(const RsUpdateEvent.failed(reason: RsUpdateError.network));
      await _settle();
      expect(flow.failure, UpdateFailure.network);
      await flow.start();
      expect(backend.downloads.length, 2);
      expect(flow.phase, UpdatePhase.downloading);
      expect(flow.failure, isNull);
      first.add(const RsUpdateEvent.failed(reason: RsUpdateError.io));
      await _settle();
      expect(flow.phase, UpdatePhase.downloading);
    });

    test('đang gửi/nhận tệp và người dùng chọn Đợi xong ⇒ không cài', () async {
      allow = false;
      final flow = flowFor(UpdateChannel.innoUser);
      await flow.start();
      backend.last.add(_ready);
      await _settle();
      expect(asked, 1);
      expect(backend.installs, isEmpty);
      expect(flow.phase, UpdatePhase.idle);
    });

    test('Android huỷ màn xác nhận ⇒ Thử lại giao lại đúng gói đã kiểm, không tải lại', () async {
      final flow = flowFor(UpdateChannel.androidApk);
      await flow.start();
      backend.last.add(_ready);
      await _settle();
      await _settle();
      expect(flow.canRetryInstall, isTrue);
      backend.installResult.complete(UpdateInstallOutcome.cancelled);
      await _settle();
      expect(flow.failure, UpdateFailure.installCancelled);
      backend.installResult = Completer();
      await flow.start();
      await _settle();
      expect(backend.downloads.length, 1);
      expect(backend.installs, [_ready, _ready]);
    });

    test('cài bị huỷ/lỗi khi app vẫn chạy ⇒ bỏ dấu mở lại', () async {
      var aborted = 0;
      final flow = UpdateFlow(
        backend: backend,
        channel: UpdateChannel.androidApk,
        beforeInstall: ({required newApp}) async => true,
        onInstallAborted: () async => aborted++,
      );
      await flow.start();
      backend.last.add(_ready);
      await _settle();
      backend.installResult.complete(UpdateInstallOutcome.cancelled);
      await _settle();
      expect(aborted, 1);
      flow.dispose();
    });

    test('Android: gói bị từ chối ở phép kiểm lần hai ⇒ Thử lại tải lại từ đầu', () async {
      final flow = flowFor(UpdateChannel.androidApk);
      await flow.start();
      backend.last.add(_ready);
      await _settle();
      backend.installResult.complete(UpdateInstallOutcome.rejected);
      await _settle();
      expect(flow.failure, UpdateFailure.integrity);
      await flow.start();
      expect(backend.downloads.length, 2);
    });

    test('Android treo ở màn xác nhận ⇒ Thử lại khi đang cài; kết quả muộn của lượt cũ bị bỏ', () async {
      final flow = flowFor(UpdateChannel.androidApk);
      await flow.start();
      backend.last.add(_ready);
      await _settle();
      await _settle();
      final stale = backend.installResult;
      backend.installResult = Completer();
      await flow.start();
      await _settle();
      expect(backend.installs.length, 2);
      stale.complete(UpdateInstallOutcome.cancelled);
      await _settle();
      expect(flow.phase, UpdatePhase.installing);
      expect(flow.failure, isNull);
    });

    test('Scoop: không tải trong app, giao thẳng trình quản lý gói', () async {
      final flow = flowFor(UpdateChannel.scoop);
      await flow.start();
      await _settle();
      expect(backend.downloads, isEmpty);
      expect(backend.installs, [null]);
    });

    test('Android còn đang chép gói ⇒ chưa cho Thử lại', () async {
      final flow = UpdateFlow(backend: backend, channel: UpdateChannel.androidApk, beforeInstall: ({required newApp}) async => true);
      await flow.start();
      backend.last.add(_ready);
      await _settle();
      await _settle();
      expect(flow.phase, UpdatePhase.installing);
      expect(flow.canRetryInstall, isFalse);
      flow.dispose();
    });

    test('rời modal ⇒ huỷ + thả gói', () async {
      final flow = flowFor(UpdateChannel.innoUser);
      await flow.start();
      flow.dispose();
      expect(backend.disposed, isTrue);
    });
  });

  // TM7b Android A (ADR-0004 mục 2.10): gói mang tên mới cài thành ứng dụng thứ hai.
  group('chuyển sang ứng dụng mang tên mới', () {
    Future<UpdateFlow> toConfirm() async {
      backend.kind = () => AndroidUpdateKind.successor;
      final flow = flowFor(UpdateChannel.androidApk);
      await flow.start();
      backend.last.add(_ready);
      await _settle();
      return flow;
    }

    test('gói cài đè chính app ⇒ cài ngay, không hỏi thêm', () async {
      final flow = flowFor(UpdateChannel.androidApk);
      await flow.start();
      backend.last.add(_ready);
      await _settle();
      expect(backend.installs, [_ready]);
      expect(askedNewApp, isFalse);
      expect(flow.installsNewApp, isFalse);
    });

    test('gói tên mới ⇒ dừng chờ người dùng; bấm cài ⇒ cài đúng gói đó ⇒ báo đã có bản mới', () async {
      final flow = await toConfirm();
      expect(flow.phase, UpdatePhase.confirmNewApp);
      expect(backend.installs, isEmpty);
      await flow.start();
      await _settle();
      expect(askedNewApp, isTrue);
      expect(backend.downloads.length, 1);
      expect(backend.installs, [_ready]);
      backend.installResult.complete(UpdateInstallOutcome.started);
      await _settle();
      expect(flow.phase, UpdatePhase.newAppInstalled);
      await flow.start();
      expect(backend.downloads.length, 1);
      expect(backend.installs.length, 1);
    });

    test('huỷ màn xác nhận ⇒ lỗi + Thử lại; báo huỷ nhưng máy đã có bản mới ⇒ coi như xong', () async {
      final flow = await toConfirm();
      await flow.start();
      await _settle();
      backend.installResult.complete(UpdateInstallOutcome.cancelled);
      await _settle();
      expect(flow.failure, UpdateFailure.installCancelled);
      backend
        ..installResult = Completer()
        ..newAppInstalled = true;
      await flow.start();
      await _settle();
      backend.installResult.complete(UpdateInstallOutcome.cancelled);
      await _settle();
      expect(flow.phase, UpdatePhase.newAppInstalled);
    });

    test('chọn Đợi xong khi đang truyền tệp ⇒ về bước xác nhận, không cài', () async {
      final flow = await toConfirm();
      allow = false;
      await flow.start();
      await _settle();
      expect(flow.phase, UpdatePhase.confirmNewApp);
      expect(backend.installs, isEmpty);
    });

    test('gói không qua phép kiểm hoặc kênh lỗi ⇒ không cài, Thử lại tải lại từ đầu', () async {
      for (final (kind, failure) in [
        (() => null, UpdateFailure.integrity),
        (() => throw StateError('kênh'), UpdateFailure.installFailed),
      ]) {
        backend = _FakeBackend()..kind = kind;
        final flow = flowFor(UpdateChannel.androidApk);
        await flow.start();
        backend.last.add(_ready);
        await _settle();
        expect(flow.failure, failure);
        expect(backend.installs, isEmpty);
        await flow.start();
        expect(backend.downloads.length, 2);
      }
    });

    test('mở modal khi bản mới đã cài ⇒ không tải lại; bản mới đã bị gỡ ⇒ về trạng thái đầu', () async {
      backend.newAppInstalled = true;
      final flow = flowFor(UpdateChannel.androidApk);
      await flow.detectNewApp();
      expect(flow.phase, UpdatePhase.newAppInstalled);
      await flow.openNewApp();
      expect(backend.opened, 1);
      expect(flow.phase, UpdatePhase.newAppInstalled);
      backend.newAppInstalled = false;
      await flow.openNewApp();
      expect(flow.phase, UpdatePhase.idle);
    });

    test('Hủy lúc đang đọc gói rồi bấm lại ⇒ vẫn phải qua bước xác nhận', () async {
      final slow = Completer<AndroidUpdateKind?>();
      backend.kind = () => slow.future;
      final flow = flowFor(UpdateChannel.androidApk);
      await flow.start();
      backend.last.add(_ready);
      await _settle();
      flow.cancel();
      expect(flow.phase, UpdatePhase.idle);
      slow.complete(AndroidUpdateKind.successor);
      await _settle();
      expect(flow.phase, UpdatePhase.idle);
      await flow.start();
      expect(backend.downloads.length, 2);
      backend.last.add(_ready);
      await _settle();
      expect(flow.phase, UpdatePhase.confirmNewApp);
      expect(backend.installs, isEmpty);
    });

    test('đang chờ xác nhận hoặc lỗi mà người dùng tự cài bản mới ⇒ nhận ra khi quay lại', () async {
      final flow = await toConfirm();
      backend.newAppInstalled = true;
      await flow.detectNewApp();
      expect(flow.phase, UpdatePhase.newAppInstalled);
    });

    test('đang lỗi mà bản mới đã có trên máy ⇒ nhận ra; bản mới bị gỡ ⇒ tải lại từ đầu', () async {
      final flow = await toConfirm();
      await flow.start();
      await _settle();
      backend.installResult.complete(UpdateInstallOutcome.rejected);
      await _settle();
      expect(flow.failure, UpdateFailure.integrity);
      backend.newAppInstalled = true;
      await flow.detectNewApp();
      expect(flow.phase, UpdatePhase.newAppInstalled);
      backend.newAppInstalled = false;
      await flow.openNewApp();
      await flow.start();
      expect(backend.downloads.length, 2);
      expect(backend.installs.length, 1);
    });

    test('bấm cài đúng lúc nhận ra bản mới đã có ⇒ không cài thêm', () async {
      final flow = await toConfirm();
      backend.newAppInstalled = true;
      final detecting = flow.detectNewApp();
      final starting = flow.start();
      await Future.wait([detecting, starting]);
      await _settle();
      expect(flow.phase, UpdatePhase.newAppInstalled);
      expect(backend.installs, isEmpty);
    });

    test('Windows không hỏi về ứng dụng mang tên mới', () async {
      backend.newAppInstalled = true;
      final flow = flowFor(UpdateChannel.innoUser);
      await flow.detectNewApp();
      expect(flow.phase, UpdatePhase.idle);
    });
  });

  group('UpdateDialog', () {
    Future<void> pump(WidgetTester tester, {UpdateFlow Function()? createFlow, UpdateChannel channel = UpdateChannel.innoUser}) async {
      await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.vi));
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            home: Scaffold(
              body: UpdateDialog(
                current: '26.11.1901',
                latest: '26.12.1501',
                channel: createFlow == null ? UpdateChannel.manual : channel,
                createFlow: createFlow,
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('bản cũ bị chặn: có Cập nhật ngay + Tải thủ công, không có Để sau', (tester) async {
      await pump(tester, createFlow: () => flowFor(UpdateChannel.innoUser));
      final s = t.lotus.updateFlow;
      expect(find.text(t.lotus.updateRequired.title), findsOneWidget);
      expect(find.text(s.updateNow), findsOneWidget);
      expect(find.text(s.manual), findsOneWidget);
      expect(find.text(t.lotus.updateRequired.export), findsOneWidget);
      expect(find.text(t.lotus.updateAvailable.later), findsNothing);
    });

    testWidgets('nút Back không đóng được modal', (tester) async {
      await pump(tester);
      final scope = tester.widget<PopScope>(find.descendant(of: find.byType(UpdateDialog), matching: find.byWidgetPredicate((w) => w is PopScope)));
      expect(scope.canPop, isFalse);
    });

    testWidgets('Cập nhật ngay ⇒ thanh tiến trình % + Hủy; lỗi ⇒ một câu + Thử lại + Tải thủ công', (tester) async {
      await pump(tester, createFlow: () => flowFor(UpdateChannel.innoUser));
      final s = t.lotus.updateFlow;
      await tester.tap(find.text(s.updateNow));
      await tester.pump();
      backend.last.add(_progress(50, 200));
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.textContaining('25%'), findsOneWidget);
      expect(find.text(t.general.cancel), findsOneWidget);
      backend.last.add(const RsUpdateEvent.failed(reason: RsUpdateError.network));
      await tester.pump();
      expect(find.text(s.errorNetwork), findsOneWidget);
      expect(find.text(s.retry), findsOneWidget);
      expect(find.text(s.manual), findsOneWidget);
    });

    testWidgets('gói tên mới: nhắc xuất dữ liệu trước, cài xong ⇒ Mở bản mới + Gỡ bản cũ', (tester) async {
      backend.kind = () => AndroidUpdateKind.successor;
      await pump(tester, createFlow: () => flowFor(UpdateChannel.androidApk), channel: UpdateChannel.androidApk);
      final s = t.lotus.updateFlow;
      await tester.tap(find.text(s.updateNow));
      await tester.pump();
      backend.last.add(_ready);
      await tester.pump();
      await tester.pump();
      expect(find.text(s.newAppConfirm), findsOneWidget);
      expect(find.text(t.lotus.updateRequired.export), findsOneWidget);
      expect(backend.installs, isEmpty);
      await tester.tap(find.text(s.newAppInstall));
      // Huỷ lượt nghe tải và `installResult` trả future của zone gốc: `pump` không chạy được phần sau nó.
      await tester.runAsync(() => _settle());
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text(s.installingNewApp), findsOneWidget);
      backend.installResult.complete(UpdateInstallOutcome.started);
      await tester.runAsync(() => _settle());
      await tester.pump();
      expect(find.text(s.newAppInstalled), findsOneWidget);
      expect(find.text(s.newAppRemoveOld), findsOneWidget);
      expect(find.text(t.lotus.updateRequired.export), findsOneWidget);
      await tester.tap(find.text(s.newAppOpen));
      await tester.pump();
      expect(backend.opened, 1);
    });

    testWidgets('màn thấp, chữ lớn ⇒ lời nhắc dữ liệu cuộn được, không tràn', (tester) async {
      tester.view
        ..physicalSize = const Size(640, 360)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      backend.kind = () => AndroidUpdateKind.successor;
      late UpdateFlow flow;
      await pump(tester, createFlow: () => flow = flowFor(UpdateChannel.androidApk), channel: UpdateChannel.androidApk);
      unawaited(flow.start());
      await tester.pump();
      backend.last.add(_ready);
      await tester.pump();
      await tester.pump();
      expect(find.text(t.lotus.updateFlow.newAppConfirm), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('quay lại app sau khi tự cài bản mới ⇒ modal đổi bước, màn thấp không tràn', (tester) async {
      tester.view
        ..physicalSize = const Size(640, 360)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester, createFlow: () => flowFor(UpdateChannel.androidApk), channel: UpdateChannel.androidApk);
      expect(find.text(t.lotus.updateFlow.newAppInstalled), findsNothing);
      backend.newAppInstalled = true;
      for (final state in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      await tester.pump();
      expect(find.text(t.lotus.updateFlow.newAppInstalled), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('kênh không tự cập nhật ⇒ chỉ Tải bản mới', (tester) async {
      await pump(tester);
      expect(find.text(t.lotus.updateFlow.updateNow), findsNothing);
      expect(find.text(t.lotus.updateRequired.download), findsOneWidget);
    });
  });
}
