// lotus-share: modal "Phiên bản không chính thức" (APP_INTEGRITY 2.3, HD-0211) - test bắt buộc của `update_gate.unofficial_test`:
// chữ ký khớp ⇒ không modal; khác ⇒ modal đúng câu chữ + hai nút; không đọc được chữ ký ⇒ modal (đóng an toàn).
import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/util/native/app_signature.dart';
import 'package:localsend_app/widget/dialogs/unofficial_dialog.dart';
import 'package:routerino/routerino.dart';

const _channel = MethodChannel('org.localsend.localsend_app/localsend');

const _title = 'Phiên bản không chính thức';
const _body =
    'Ứng dụng này đã bị sửa đổi hoặc không được tải từ nguồn chính thức nên không thể kết nối với hệ thống TsuMIND. '
    'Hãy tải bản chính thức tại tsumind.com.';

/// Mở màn có nút gọi [blockIfUnofficial]; trả kết quả và số lần [onUnofficial] chạy.
Future<({bool? blocked, int stops})> _run(WidgetTester tester, Future<AppSignature> Function() read) async {
  await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.vi));
  bool? blocked;
  var stops = 0;
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        navigatorKey: Routerino.navigatorKey,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                blocked = await blockIfUnofficial(
                  read: read,
                  onUnofficial: () async => stops++,
                );
              },
              child: const Text('mo'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('mo'));
  await tester.pumpAndSettle();
  return (blocked: blocked, stops: stops);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void mock(Future<Object?> Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, handler);
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null));
  }

  group('readAppSignatureAndroid', () {
    test('chỉ "official" là chính thức; khác, null hay lỗi kênh ⇒ không chính thức', () async {
      final cases = <Object? Function(), AppSignature>{
        () => 'official': AppSignature.official,
        () => 'unofficial': AppSignature.unofficial,
        () => 'unknown': AppSignature.unofficial,
        () => null: AppSignature.unofficial,
        () => throw PlatformException(code: 'X'): AppSignature.unofficial,
        () => throw MissingPluginException(): AppSignature.unofficial,
      };
      for (final entry in cases.entries) {
        final calls = <String>[];
        mock((call) async {
          calls.add(call.method);
          return entry.key();
        });
        expect(await readAppSignatureAndroid(), entry.value);
        expect(calls, ['getSelfSignature']);
      }
    });

    test('Kotlin trả đúng ba giá trị mà Dart đọc', () {
      final kotlin = File('android/app/src/main/kotlin/org/localsend/localsend_app/UpdateInstaller.kt').readAsStringSync();
      for (final v in ['"official"', '"unofficial"', '"unknown"']) {
        expect(kotlin, contains(v));
      }
      final activity = File('android/app/src/main/kotlin/org/localsend/localsend_app/MainActivity.kt').readAsStringSync();
      expect(activity, contains('"getSelfSignature"'));
      expect(activity, contains('UpdateInstaller.selfSignature('));
    });
  });

  group('blockIfUnofficial', () {
    testWidgets('chữ ký khớp ⇒ không modal, không dừng máy chủ', (tester) async {
      final r = await _run(tester, () async => AppSignature.official);
      expect(r.blocked, isFalse);
      expect(r.stops, 0);
      expect(find.byType(UnofficialDialog), findsNothing);
    });

    testWidgets('chữ ký khác ⇒ modal đúng câu chữ, hai nút, không đóng bằng Back', (tester) async {
      final calls = <String>[];
      mock((call) async {
        calls.add(call.method);
        return true;
      });
      final r = await _run(tester, () async => AppSignature.unofficial);
      expect(r.stops, 1);
      expect(find.byType(UnofficialDialog), findsOneWidget);
      expect(find.text(_title), findsOneWidget);
      expect(find.text(_body), findsOneWidget);
      final buttons = find.descendant(of: find.byType(AlertDialog), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));
      expect(buttons, findsNWidgets(2));
      expect(find.widgetWithText(FilledButton, 'Tải bản chính thức'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Xuất dữ liệu'), findsOneWidget);

      // Chạm ra ngoài hoặc Back không đóng modal.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.byType(UnofficialDialog), findsOneWidget);
      final popped = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(popped, isTrue);
      expect(find.byType(UnofficialDialog), findsOneWidget);
      expect(calls, ['moveToBack'], reason: 'Android: Back đưa app về nền (HD-0203)');
      expect(r.blocked, isNull, reason: 'modal còn mở thì hàm chưa trả');
    });

    testWidgets('không đọc được chữ ký (lỗi kênh) ⇒ modal', (tester) async {
      mock((call) async => throw PlatformException(code: 'ERR'));
      final r = await _run(tester, readAppSignatureAndroid);
      expect(r.stops, 1);
      expect(find.byType(UnofficialDialog), findsOneWidget);
      expect(find.text(_title), findsOneWidget);
    });
  });
}
