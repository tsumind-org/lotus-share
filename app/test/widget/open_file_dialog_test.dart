// Hộp "Mở tệp tin" tự đóng sau 5 giây: chỉ được đóng chính nó, không đóng màn mở sau (từng huỷ lượt gửi đang chờ).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/widget/dialogs/open_file_dialog.dart';
import 'package:localsend_isolates/model/file_type.dart';
import 'package:routerino/routerino.dart';

void main() {
  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: Routerino.navigatorKey,
        home: const Scaffold(body: Text('trang chủ')),
      ),
    );
    // ignore: unawaited_futures
    OpenFileDialog.open(Routerino.context, filePath: '/tmp/a.bin', fileType: FileType.other, openGallery: false);
    await tester.pumpAndSettle();
    expect(find.byType(OpenFileDialog), findsOneWidget);
  }

  Future<void> hetGio(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
  }

  testWidgets('hết giờ thì tự đóng', (tester) async {
    await open(tester);
    await hetGio(tester);
    expect(find.byType(OpenFileDialog), findsNothing);
    expect(find.text('trang chủ'), findsOneWidget);
  });

  testWidgets('mở màn khác trước khi hết giờ ⇒ màn đó còn nguyên, hộp vẫn đóng', (tester) async {
    await open(tester);
    // ignore: unawaited_futures
    Navigator.of(Routerino.context).push<void>(MaterialPageRoute(builder: (_) => const Scaffold(body: Text('đang gửi'))));
    await hetGio(tester);
    expect(find.text('đang gửi'), findsOneWidget);
    expect(find.byType(OpenFileDialog, skipOffstage: false), findsNothing);
  });
}
