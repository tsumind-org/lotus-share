// lotus-share: modal trước khi ra ngoài app + modal Ủng hộ (PRODUCT_POLICY 3.7, 3.9, HD-0101).
// Bản cửa hàng: CI chạy lại tệp này với `--dart-define=TSU_KENH=play` để kiểm nút Ủng hộ bị bỏ.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/config/fork_config.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/pages/about/about_page.dart';
import 'package:localsend_app/widget/dialogs/open_external_dialog.dart';
import 'package:refena_flutter/refena_flutter.dart';

const _kenh = String.fromEnvironment('TSU_KENH');

Future<void> _pump(WidgetTester tester, Widget home) async {
  await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.vi));
  await tester.pumpWidget(
    RefenaScope(
      child: TranslationProvider(child: MaterialApp(home: home)),
    ),
  );
}

Future<void> _open(WidgetTester tester, Future<void> Function(BuildContext context) action) async {
  await _pump(
    tester,
    Scaffold(
      body: Builder(
        builder: (context) => TextButton(onPressed: () async => action(context), child: const Text('mo')),
      ),
    ),
  );
  await tester.tap(find.text('mo'));
  await tester.pumpAndSettle();
}

void main() {
  late List<Uri> opened;
  Future<bool> launch(Uri uri) async {
    opened.add(uri);
    return true;
  }

  setUp(() => opened = []);

  Future<void> show(WidgetTester tester, [String url = 'HTTPS://tsumind.com:443/']) =>
      _open(tester, (c) => openExternal(c, url, destination: t.lotus.openExternal.homepage, launch: launch));

  testWidgets('hiện modal đúng câu chữ, chưa mở; bấm Mở ⇒ mở đúng một lần chuỗi tuần tự hoá lại', (tester) async {
    await show(tester);
    expect(find.text('Mở trang chủ trên tsumind.com?'), findsOneWidget);
    expect(find.text('https://tsumind.com/', findRichText: true), findsOneWidget);
    expect(opened, isEmpty);
    await tester.tap(find.widgetWithText(FilledButton, 'Mở trang chủ'));
    await tester.pumpAndSettle();
    expect(opened.map((u) => u.toString()), ['https://tsumind.com/']);
    expect(find.byType(OpenExternalDialog), findsNothing);
  });

  testWidgets('Huỷ, Enter (focus mặc định), Esc, nút quay lại, chạm ngoài ⇒ không mở', (tester) async {
    final ways = <Future<void> Function()>[
      () => tester.tap(find.widgetWithText(TextButton, t.general.cancel)),
      () => tester.sendKeyEvent(LogicalKeyboardKey.enter),
      () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
      () => tester.binding.handlePopRoute(),
      () => tester.tapAt(const Offset(5, 5)),
    ];
    for (var i = 0; i < ways.length; i++) {
      await show(tester);
      expect(find.byType(OpenExternalDialog), findsOneWidget);
      await ways[i]();
      await tester.pumpAndSettle();
      expect(find.byType(OpenExternalDialog), findsNothing, reason: 'cách $i');
    }
    expect(opened, isEmpty);
  });

  testWidgets('ngoài danh sách trắng ⇒ không modal, không mở', (tester) async {
    await show(tester, 'https://tsumind.com.evil.vn/');
    expect(find.byType(AlertDialog), findsNothing);
    expect(opened, isEmpty);
  });

  testWidgets('liên kết do thiết bị khác gửi: luôn hỏi trước, trả về lựa chọn', (tester) async {
    final results = <bool>[];
    for (final agree in [false, true]) {
      await _open(tester, (c) async => results.add(await openReceivedLink(c, Uri.parse('https://example.com/a'), launch: launch)));
      expect(find.text('Mở liên kết trên example.com?'), findsOneWidget);
      await tester.tap(agree ? find.byType(FilledButton) : find.widgetWithText(TextButton, t.general.cancel));
      await tester.pumpAndSettle();
    }
    expect(results, [false, true]);
    expect(opened.map((u) => u.toString()), ['https://example.com/a']);
  });

  testWidgets('modal Ủng hộ đúng nguyên văn; nút chính qua modal xác nhận', (tester) async {
    await _open(tester, (c) => showSupportDialog(c, launch: launch));
    expect(find.text('Ủng hộ tính năng mới'), findsOneWidget);
    expect(
      find.text(
        'Lotus Share được tác giả xây dựng từ nhu cầu thực tế hằng ngày và phát hành miễn phí, không quảng cáo, không thu thập dữ liệu.\n\n'
        'Nếu Lotus Share có ích với bạn, khoản ủng hộ giúp tác giả có thêm thời gian phát triển tính năng mới cho Lotus Share. '
        'Ủng hộ là tự nguyện và không mở khoá gì thêm: mọi tính năng vẫn miễn phí cho tất cả mọi người.\n\n'
        'Kênh ủng hộ được công bố duy nhất tại tsumind.com.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Mở trang ủng hộ'));
    await tester.pumpAndSettle();
    expect(opened, isEmpty);
    expect(find.text('Mở trang ủng hộ trên tsumind.com?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Mở trang ủng hộ'));
    await tester.pumpAndSettle();
    expect(opened.map((u) => u.toString()), [forkSupportPageUrl]);
  });

  testWidgets('nút Ủng hộ ở Giới thiệu có ở bản thường, không có ở bản play/appstore', (tester) async {
    await _pump(tester, const AboutPage());
    const store = _kenh == 'play' || _kenh == 'appstore';
    expect(forkSupportEnabled, !store);
    expect(find.text('Ủng hộ', skipOffstage: false), store ? findsNothing : findsOneWidget);
  });
}
