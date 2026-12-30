// lotus-share: ứng dụng mang tên gói mới nhắc một lần nhập dữ liệu rồi gỡ bản mang tên cũ (ADR-0004 mục 2.10).

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/pages/settings_backup_page.dart';
import 'package:localsend_app/widget/dialogs/old_app_dialog.dart';
import 'package:routerino/routerino.dart';

const _channel = MethodChannel('org.localsend.localsend_app/localsend');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> calls;
  late Object? installed;
  late bool shown;
  late bool canShow;

  setUp(() {
    calls = [];
    installed = true;
    shown = false;
    canShow = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call.method);
      if (installed is Exception) {
        throw installed!;
      }
      return call.method == 'isPredecessorInstalled' ? installed : true;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null));
  });

  Future<void> run(WidgetTester tester) async {
    await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.vi));
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          navigatorKey: Routerino.navigatorKey,
          home: Scaffold(
            body: TextButton(
              onPressed: () async => remindOldApp(
                alreadyShown: () => shown,
                markShown: () async => shown = true,
                canShow: () => canShow,
              ),
              child: const Text('mo'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('mo'));
    await tester.pumpAndSettle();
  }

  testWidgets('bản cũ còn trên máy ⇒ nhắc, bỏ qua được, lần sau không nhắc nữa', (tester) async {
    await run(tester);
    expect(find.byType(OldAppDialog), findsOneWidget);
    expect(shown, isTrue);
    await tester.tap(find.text('Để sau'));
    await tester.pumpAndSettle();
    expect(find.byType(OldAppDialog), findsNothing);

    await tester.tap(find.text('mo'));
    await tester.pumpAndSettle();
    expect(find.byType(OldAppDialog), findsNothing);
    expect(calls, ['isPredecessorInstalled'], reason: 'đã nhắc thì không hỏi Android nữa');
  });

  testWidgets('không có bản cũ hoặc kênh lỗi ⇒ không nhắc, không đánh dấu', (tester) async {
    for (final v in <Object?>[false, null, PlatformException(code: 'X'), MissingPluginException()]) {
      installed = v;
      await run(tester);
      expect(find.byType(OldAppDialog), findsNothing);
      expect(shown, isFalse);
    }
  });

  testWidgets('đang khoá ⇒ không nhắc, để dành cho lần mở sau', (tester) async {
    canShow = false;
    await run(tester);
    expect(find.byType(OldAppDialog), findsNothing);
    expect(shown, isFalse);
  });

  testWidgets('Nhập dữ liệu mở trang Sao lưu; Gỡ bản cũ mở trang thông tin; gỡ xong thì tự đóng', (tester) async {
    await run(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Nhập dữ liệu'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsBackupPage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(OldAppDialog), findsOneWidget);

    await tester.tap(find.text('Gỡ bản cũ'));
    await tester.pumpAndSettle();
    expect(calls.last, 'openPredecessorDetails');

    Future<void> leaveAndReturn() async {
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await tester.pumpAndSettle();
    }

    await leaveAndReturn();
    expect(find.byType(OldAppDialog), findsOneWidget, reason: 'chưa gỡ thì hộp thoại còn');
    installed = false;
    await leaveAndReturn();
    expect(find.byType(OldAppDialog), findsNothing);
  });
}
