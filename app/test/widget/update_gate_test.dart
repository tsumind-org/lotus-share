// lotus-share: cổng phiên bản (APP_INTEGRITY.md 2.2, mục 6; ADR-0004 mục 2.2). Phép kiểm chữ ký, hạn, chống phát lại nằm ở lõi Rust
// (`packages/core/src/update/versions_tests.rs`); ở đây là lúc nào kiểm, lúc nào khoá và modal khoá hiện ra.
import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/provider/file_transfer_provider.dart';
import 'package:localsend_app/util/update_channel.dart';
import 'package:localsend_app/util/update_check.dart';
import 'package:localsend_app/util/update_gate.dart';
import 'package:localsend_app/widget/dialogs/persistent_dialog.dart';
import 'package:localsend_app/widget/dialogs/update_dialog.dart';
import 'package:localsend_isolates/model/session_status.dart';
import 'package:localsend_isolates/rust/api/update.dart';
import 'package:routerino/routerino.dart';

const _current = '26.12.2502';
const _newer = '26.12.3001';

/// Bản kê giả: `body` là phiên bản mới nhất, hoặc `hong` khi lõi Rust không chấp nhận.
RsSignedManifest _manifest(String latest) => RsSignedManifest(body: latest, sig: 's');

class _Env {
  RsSignedManifest? stored;

  /// `null` = mất mạng.
  RsSignedManifest? server;
  Completer<RsSignedManifest?>? pendingRefresh;
  var refreshes = 0;
  Object? progress;
  var asking = false;
  var pending = 0;
  var saveFails = false;
  var loadFails = false;
  late ValueListenable<String> shown;
  var badgeFails = false;
  final locks = <String>[];
  final badges = <UpdateBadgeLevel>[];

  /// Bản kê kênh App Store: có bản mới nhưng chưa dưới `min`.
  var mustUpdate = true;
  DateTime? lastReminder;
  var reminderSaveFails = false;
  Completer<void>? openReminder;
  Completer<void>? savingReminder;
  final reminders = <String>[];
  DateTime clock = DateTime(2026, 12, 25, 8);

  late final gate = UpdateGate(
    loadCached: () => loadFails ? throw StateError('sai kiểu') : stored,
    save: (m) async => saveFails ? throw StateError('đĩa đầy') : stored = m,
    evaluate: (m) =>
        m.body == 'hong' ? null : RsVersionStatus(latest: m.body, behind: m.body == _current ? 0 : 1, mustUpdate: mustUpdate && m.body != _current),
    refresh: (_) {
      refreshes++;
      return pendingRefresh?.future ?? Future.value(server);
    },
    onBadge: (l) async {
      badges.add(l);
      if (badgeFails) {
        throw StateError('khay lỗi');
      }
    },
    onPendingLock: () => pending++,
    onLock: (latest) async {
      shown = latest;
      locks.add(latest.value);
    },
    onRemind: (latest) async {
      reminders.add(latest);
      await openReminder?.future;
    },
    canRemind: () => progress == null && !asking,
    loadLastReminder: () => lastReminder,
    saveLastReminder: (at) async {
      await savingReminder?.future;
      reminderSaveFails ? throw StateError('đĩa đầy') : lastReminder = at;
    },
    transferProgress: () => progress,
    now: () => clock,
  );
}

void main() {
  late _Env env;

  setUp(() => env = _Env());
  tearDown(() => env.gate.dispose());

  testWidgets('đang là bản mới nhất ⇒ không khoá, bản kê được lưu', (tester) async {
    env.server = _manifest(_current);
    await env.gate.start();
    expect(env.locks, isEmpty);
    expect(env.badges, [UpdateBadgeLevel.none]);
    expect(env.stored, isNotNull);
    env.gate.dispose();
  });

  testWidgets('bản kê đã lưu cho biết có bản mới ⇒ khoá ngay, không chờ mạng', (tester) async {
    env.stored = _manifest(_newer);
    await env.gate.start();
    expect(env.locks, [_newer]);
    expect(env.badges, [UpdateBadgeLevel.warning]);
    expect(env.refreshes, 1);
  });

  testWidgets('khoá từ bản đệm rồi bản kê mới chỉ tới bản cao hơn ⇒ modal đổi theo, không khoá lần hai', (tester) async {
    env
      ..stored = _manifest(_newer)
      ..server = _manifest('26.12.3101');
    await env.gate.start();
    expect(env.locks, [_newer]);
    expect(env.shown.value, '26.12.3101');
    expect(env.stored!.body, '26.12.3101');
  });

  testWidgets('bản nâng nhầm đã được rút ⇒ bản kê mới được lưu, lần mở sau không khoá', (tester) async {
    env
      ..stored = _manifest(_newer)
      ..server = _manifest(_current);
    await env.gate.start();
    expect(env.stored!.body, _current);
    final next = _Env()..stored = env.stored;
    await next.gate.start();
    expect(next.locks, isEmpty);
    next.gate.dispose();
  });

  testWidgets('không lưu hoặc không đọc được bản đệm ⇒ vẫn khoá', (tester) async {
    for (final e in [_Env()..saveFails = true, _Env()..loadFails = true]) {
      e.server = _manifest(_newer);
      await e.gate.start();
      expect(e.locks, [_newer]);
    }
  });

  testWidgets('tải bản kê hỏng ⇒ thử lại sau 15 phút, không chờ 6 giờ', (tester) async {
    await env.gate.start();
    env.server = _manifest(_newer);
    await tester.pump(const Duration(minutes: 15));
    expect(env.locks, [_newer]);
  });

  testWidgets('vẽ huy hiệu lỗi ⇒ vẫn khoá', (tester) async {
    env
      ..stored = _manifest(_newer)
      ..badgeFails = true;
    await env.gate.start();
    expect(env.locks, [_newer]);
  });

  testWidgets('mất mạng, bản kê đã lưu hết hạn hay hỏng ⇒ không khoá', (tester) async {
    for (final stored in [null, _manifest('hong')]) {
      final e = _Env()..stored = stored;
      await e.gate.start();
      expect(e.gate.isLocked, isFalse);
      expect(e.locks, isEmpty);
      expect(e.badges, isEmpty);
      e.gate.dispose();
    }
  });

  testWidgets('đang chạy: đủ 6 giờ thì kiểm lại và khoá khi có bản mới', (tester) async {
    env.server = _manifest(_current);
    await env.gate.start();
    env.server = _manifest(_newer);
    env.clock = env.clock.add(const Duration(hours: 5, minutes: 59));
    await tester.pump(const Duration(minutes: 15));
    expect(env.refreshes, 1);
    env.clock = env.clock.add(const Duration(minutes: 1));
    await tester.pump(const Duration(minutes: 15));
    expect(env.refreshes, 2);
    expect(env.locks, [_newer]);
    // Đã khoá thì thôi kiểm.
    env.clock = env.clock.add(const Duration(days: 1));
    await tester.pump(const Duration(minutes: 30));
    expect(env.refreshes, 2);
    expect(env.locks, hasLength(1));
  });

  testWidgets('đồng hồ máy bị chỉnh lùi ⇒ kiểm lại, không chờ tới mốc cũ', (tester) async {
    env.server = _manifest(_current);
    await env.gate.start();
    env.clock = env.clock.subtract(const Duration(days: 30));
    await env.gate.onTick();
    expect(env.refreshes, 2);
    env.gate.dispose();
  });

  testWidgets('quay lại từ nền: dưới 30 phút không kiểm, từ 30 phút thì kiểm', (tester) async {
    env.server = _manifest(_current);
    await env.gate.start();
    Future<void> background(Duration d) async {
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      env.clock = env.clock.add(d);
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await tester.pump();
    }

    await background(const Duration(minutes: 29));
    expect(env.refreshes, 1);
    await background(const Duration(minutes: 30));
    expect(env.refreshes, 2);
    env.gate.dispose();
  });

  testWidgets('hai lượt kiểm chồng nhau ⇒ một lượt mạng, khoá một lần', (tester) async {
    env.pendingRefresh = Completer();
    final first = env.gate.check();
    final second = env.gate.check();
    env.pendingRefresh!.complete(_manifest(_newer));
    await Future.wait([first, second]);
    expect(env.refreshes, 1);
    expect(env.locks, [_newer]);
  });

  testWidgets('đang truyền tệp ⇒ từ chối phiên mới, chờ xong rồi mới khoá', (tester) async {
    env
      ..server = _manifest(_newer)
      ..progress = 0;
    await env.gate.start();
    expect(env.gate.isLocked, isTrue);
    expect(env.pending, 1);
    // Chậm nhưng vẫn có byte mới thì chờ, bao lâu cũng được.
    for (var i = 1; i <= 10; i++) {
      await tester.pump(const Duration(minutes: 4));
      env.progress = i;
    }
    // Khe giữa hai lần thử lại một tệp không tính là xong.
    env.progress = null;
    await tester.pump(const Duration(seconds: 2));
    env.progress = 99;
    await tester.pump(const Duration(seconds: 2));
    expect(env.locks, isEmpty);
    env.progress = null;
    await tester.pump(const Duration(seconds: 4));
    expect(env.locks, [_newer]);
  });

  testWidgets('phiên truyền bị kẹt ⇒ khoá sau 5 phút', (tester) async {
    env
      ..server = _manifest(_newer)
      ..progress = 7;
    await env.gate.start();
    await tester.pump(const Duration(minutes: 4, seconds: 58));
    expect(env.locks, isEmpty);
    await tester.pump(const Duration(seconds: 2));
    expect(env.locks, [_newer]);
  });

  group('iPhone (APP_INTEGRITY 2.2.2)', () {
    setUp(() => env.mustUpdate = false);

    testWidgets('có bản mới, chưa dưới min hoặc bản kê không có min ⇒ nhắc, không khoá', (tester) async {
      env.server = _manifest(_newer);
      await env.gate.start();
      expect(env.reminders, [_newer]);
      expect(env.gate.isLocked, isFalse);
      expect(env.locks, isEmpty);
      expect(env.badges, [UpdateBadgeLevel.warning]);
      env.gate.dispose();
    });

    testWidgets('dưới min ⇒ khoá, không nhắc', (tester) async {
      env
        ..mustUpdate = true
        ..server = _manifest(_newer);
      await env.gate.start();
      expect(env.locks, [_newer]);
      expect(env.reminders, isEmpty);
    });

    testWidgets('đang là bản mới nhất ⇒ không nhắc', (tester) async {
      env.server = _manifest(_current);
      await env.gate.start();
      expect(env.reminders, isEmpty);
      env.gate.dispose();
    });

    testWidgets('tối đa một lần mỗi ngày, kể cả khi mở lại app', (tester) async {
      env.server = _manifest(_newer);
      await env.gate.start();
      env.gate.dispose();
      final reopened = _Env()
        ..mustUpdate = false
        ..stored = env.stored
        ..server = env.server
        ..lastReminder = env.lastReminder
        ..clock = env.clock.add(const Duration(hours: 23));
      await reopened.gate.start();
      expect(reopened.reminders, isEmpty);
      reopened.clock = reopened.clock.add(const Duration(hours: 1));
      await reopened.gate.onShown();
      expect(reopened.reminders, [_newer]);
      reopened.gate.dispose();
    });

    testWidgets('lời nhắc chưa đóng ⇒ không nhắc chồng, vẫn kiểm và khoá được', (tester) async {
      env
        ..openReminder = Completer()
        ..server = _manifest(_newer);
      await env.gate.start();
      env.clock = env.clock.add(const Duration(days: 2));
      await env.gate.onTick();
      expect(env.reminders, hasLength(1));
      expect(env.refreshes, 2);
      env
        ..mustUpdate = true
        ..clock = env.clock.add(const Duration(days: 1));
      await env.gate.onTick();
      expect(env.locks, [_newer]);
    });

    testWidgets('đang truyền tệp ⇒ chờ xong mới nhắc', (tester) async {
      env
        ..progress = 1
        ..server = _manifest(_newer);
      await env.gate.start();
      expect(env.reminders, isEmpty);
      env.progress = null;
      await env.gate.onTick();
      expect(env.reminders, [_newer]);
      env.gate.dispose();
    });

    testWidgets('đang hỏi nhận tệp ⇒ chờ xong mới nhắc', (tester) async {
      env
        ..asking = true
        ..server = _manifest(_newer);
      await env.gate.start();
      expect(env.reminders, isEmpty);
      env.asking = false;
      await env.gate.onShown();
      expect(env.reminders, [_newer]);
      env.gate.dispose();
    });

    testWidgets('khoá trong lúc đang ghi mốc nhắc ⇒ không nhắc chồng lên modal khoá', (tester) async {
      for (final saveFails in [false, true]) {
        final e = _Env()
          ..mustUpdate = false
          ..reminderSaveFails = saveFails
          ..savingReminder = Completer()
          ..stored = _manifest(_newer);
        final starting = e.gate.start();
        await tester.pump();
        e
          ..mustUpdate = true
          ..server = _manifest(_newer);
        await e.gate.check();
        expect(e.locks, [_newer]);
        e.savingReminder!.complete();
        await starting;
        expect(e.reminders, isEmpty);
      }
    });

    testWidgets('không ghi được mốc nhắc ⇒ chỉ nhắc một lần trong lần mở này', (tester) async {
      env
        ..reminderSaveFails = true
        ..server = _manifest(_newer);
      await env.gate.start();
      await env.gate.onTick();
      expect(env.reminders, hasLength(1));
      env.gate.dispose();
    });

    testWidgets('hộp nhắc đóng được, có nút Cập nhật', (tester) async {
      await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.vi));
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            navigatorKey: Routerino.navigatorKey,
            home: const Scaffold(body: Text('trang chủ')),
          ),
        ),
      );
      unawaited(
        showDialog<void>(
          context: Routerino.navigatorKey.currentContext!,
          builder: (_) => const UpdateReminderDialog(current: _current, latest: _newer),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(t.lotus.updateAvailable.title(latest: _newer)), findsOneWidget);
      expect(find.text(t.lotus.updateAvailable.update), findsOneWidget);
      await tester.tap(find.text(t.lotus.updateAvailable.later));
      await tester.pumpAndSettle();
      expect(find.text('trang chủ'), findsOneWidget);
      expect(find.byType(UpdateReminderDialog), findsNothing);
    });
  });

  test('dấu tiến độ: chỉ tính phiên đang gửi, đổi khi tệp có byte mới', () {
    final files = FileTransferNotifier();
    expect(transferProgressOf([('a', SessionStatus.waiting), ('b', SessionStatus.finished)], files), isNull);
    Object? at() => transferProgressOf([('a', SessionStatus.sending)], files);
    final before = at();
    expect(before, isNotNull);
    expect(at(), before);
    files.setProgress(sessionId: 'a', fileId: 'f', progress: 0.001);
    final after = at();
    expect(after, isNot(before));
    files.setProgress(sessionId: 'khác', fileId: 'f', progress: 0.5);
    expect(at(), after);
  });

  testWidgets('có bản mới, chưa dưới mức tối thiểu: khoá, không có nút bỏ qua', (tester) async {
    await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.vi));
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          navigatorKey: Routerino.navigatorKey,
          home: const Scaffold(body: Text('trang chủ')),
        ),
      ),
    );
    final gate = UpdateGate(
      loadCached: () => null,
      save: (_) async {},
      evaluate: (m) => RsVersionStatus(latest: m.body, behind: 1, mustUpdate: true),
      refresh: (_) async => _manifest(_newer),
      onBadge: (_) async {},
      transferProgress: () => null,
      onPendingLock: () {},
      onRemind: (_) async => fail('không được nhắc'),
      canRemind: () => true,
      loadLastReminder: () => null,
      saveLastReminder: (_) async {},
      onLock: (latest) => showPersistentDialog(
        (_) => UpdateDialog(current: _current, latest: latest.value, channel: UpdateChannel.manual, createFlow: null),
      ),
    );
    await gate.start();
    await tester.pumpAndSettle();

    expect(find.text(t.lotus.updateRequired.title), findsOneWidget);
    expect(find.text(t.lotus.updateRequired.body(current: _current, latest: _newer)), findsOneWidget);
    expect(find.text(t.lotus.updateRequired.download), findsOneWidget);
    expect(find.text(t.lotus.updateRequired.export), findsOneWidget);
    expect(find.text(t.lotus.updateAvailable.later), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text(t.lotus.updateRequired.title), findsOneWidget);
  });
}
