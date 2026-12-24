// lotus-share (LS1 mục A): nút Dán trong hộp thoại gửi văn bản - chèn tại con trỏ, thay vùng chọn, giữ nguyên văn bản.
import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/widget/dialogs/message_input_dialog.dart';

const _vietMixed = 'Xin chào 🌸\n  Tiếng Việt dựng sẵn: ệ, tổ hợp: ệ  \n\tdòng 3 ';

Future<TextEditingController> _pump(
  WidgetTester tester, {
  String? initialText,
  required Future<String?> Function() reader,
  void Function()? onRead,
}) async {
  await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.vi));
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        home: Scaffold(
          body: MessageInputDialog(
            initialText: initialText,
            clipboardReader: () {
              onRead?.call();
              return reader();
            },
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  final field = tester.widget<EditableText>(find.byType(EditableText));
  return field.controller;
}

void main() {
  group('insertPastedText', () {
    test('ô trống: đặt toàn bộ', () {
      final v = insertPastedText(TextEditingValue.empty, 'abc');
      expect(v.text, 'abc');
      expect(v.selection.baseOffset, 3);
    });

    test('chèn giữa tại con trỏ', () {
      const value = TextEditingValue(text: 'ac', selection: TextSelection.collapsed(offset: 1));
      final v = insertPastedText(value, 'b');
      expect(v.text, 'abc');
      expect(v.selection.baseOffset, 2);
    });

    test('thay vùng đang chọn', () {
      const value = TextEditingValue(text: 'a---d', selection: TextSelection(baseOffset: 1, extentOffset: 4));
      final v = insertPastedText(value, 'bc');
      expect(v.text, 'abcd');
      expect(v.selection.baseOffset, 3);
    });

    test('selection không hợp lệ: nối vào cuối', () {
      const value = TextEditingValue(text: 'ab', selection: TextSelection.collapsed(offset: -1));
      expect(insertPastedText(value, 'c').text, 'abc');
    });

    test('giữ nguyên byte: tiếng Việt tổ hợp/dựng sẵn, emoji, nhiều dòng, khoảng trắng đầu cuối', () {
      final v = insertPastedText(TextEditingValue.empty, _vietMixed);
      expect(utf8.encode(v.text), utf8.encode(_vietMixed));
    });
  });

  testWidgets('không đọc bộ nhớ tạm khi mở hộp thoại, chỉ khi bấm Dán', (tester) async {
    var reads = 0;
    final controller = await _pump(tester, reader: () async => _vietMixed, onRead: () => reads++);
    expect(reads, 0);

    await tester.tap(find.byKey(const ValueKey('lotus-message-paste')));
    await tester.pump();
    expect(reads, 1);
    expect(utf8.encode(controller.text), utf8.encode(_vietMixed));
  });

  testWidgets('dán chèn vào giữa văn bản có sẵn (initialText chia sẻ từ app khác)', (tester) async {
    final controller = await _pump(tester, initialText: 'đầu cuối', reader: () async => 'giữa ');
    controller.selection = const TextSelection.collapsed(offset: 4);
    await tester.tap(find.byKey(const ValueKey('lotus-message-paste')));
    await tester.pump();
    expect(controller.text, 'đầu giữa cuối');
  });

  testWidgets('bộ nhớ tạm rỗng: báo sau cú bấm, không đổi nội dung', (tester) async {
    final controller = await _pump(tester, initialText: 'giữ', reader: () async => null);
    expect(find.text('Bộ nhớ tạm không có văn bản'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('lotus-message-paste')));
    await tester.pump();
    expect(find.text('Bộ nhớ tạm không có văn bản'), findsOneWidget);
    expect(controller.text, 'giữ');
  });

  testWidgets('nút Xoá + đếm ký tự (đếm theo ký tự hiển thị)', (tester) async {
    final controller = await _pump(tester, initialText: 'ệ🌸', reader: () async => '');
    expect(find.text('2 ký tự'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lotus-message-clear')));
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(find.byKey(const ValueKey('lotus-message-clear')), findsNothing);
  });

  testWidgets('nút Dán có vùng chạm >= 48x48', (tester) async {
    await _pump(tester, reader: () async => '');
    final size = tester.getSize(find.byKey(const ValueKey('lotus-message-paste')));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });
}
