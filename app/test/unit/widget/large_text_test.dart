// Cỡ chữ trợ năng lớn trên màn 4,7 inch (iPhone 8): tên máy không đẩy nút ra ngoài, ô chọn không cắt chữ.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/widget/column_list_view.dart';
import 'package:localsend_app/widget/custom_dropdown_button.dart';
import 'package:localsend_app/widget/one_line_text.dart';

void main() {
  Widget app(Widget child) => MaterialApp(
    home: MediaQuery(
      data: const MediaQueryData(textScaler: TextScaler.linear(2)),
      child: Scaffold(body: child),
    ),
  );

  testWidgets('tên máy dài vẫn một dòng, nút phía dưới còn trong màn', (tester) async {
    tester.view.physicalSize = const Size(375, 587);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      app(
        const ColumnListView(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: 248),
                  OneLineText('Chuối Dễ Thương Nhỏ Xinh', style: TextStyle(fontSize: 48)),
                ],
              ),
            ),
            Text('nút', key: Key('nut')),
          ],
        ),
      ),
    );
    expect(tester.getRect(find.byKey(const Key('nut'))).bottom, lessThanOrEqualTo(587));
    expect(tester.getRect(find.byType(FittedBox)).width, lessThanOrEqualTo(375));
  });

  testWidgets('ô chọn thu nhỏ chữ thay vì cắt', (tester) async {
    await tester.pumpWidget(
      app(
        Center(
          child: SizedBox(
            width: 150,
            child: CustomDropdownButton<int>(
              value: 1,
              items: const [DropdownMenuItem(value: 1, alignment: Alignment.center, child: Text('Hệ thống'))],
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    final chu = find.descendant(of: find.byType(FittedBox), matching: find.text('Hệ thống'));
    expect(chu, findsOneWidget);
    final o = tester.getRect(find.byType(CustomDropdownButton<int>));
    final r = tester.getRect(chu);
    expect(r.left >= o.left && r.right <= o.right, isTrue, reason: '$r ngoài $o');
    // Hộp chữ rộng bằng đúng một dòng, tức không bị xuống dòng rồi cắt.
    expect(tester.renderObject<RenderBox>(chu).size.height, lessThan(60));
  });
}
