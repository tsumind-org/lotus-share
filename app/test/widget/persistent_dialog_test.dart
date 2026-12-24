// lotus-share: modal khoá (cập nhật bắt buộc, phiên bản không chính thức) không bị điều hướng của app gỡ mất (rà #232).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/widget/dialogs/persistent_dialog.dart';
import 'package:routerino/routerino.dart';

void main() {
  const modal = Text('modal khoá');

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: Routerino.navigatorKey,
        home: const Scaffold(body: Text('trang chủ')),
      ),
    );
    showPersistentDialog((_) => const PopScope(canPop: false, child: AlertDialog(content: modal))); // ignore: unawaited_futures
    await tester.pumpAndSettle();
    expect(find.text('modal khoá'), findsOneWidget);
  }

  testWidgets('popUntilRoot (chọn tệp xong, gửi xong) ⇒ modal hiện lại', (tester) async {
    await open(tester);
    for (var i = 0; i < 2; i++) {
      Routerino.context.popUntilRoot();
      await tester.pumpAndSettle();
      expect(find.text('modal khoá'), findsOneWidget);
    }
  });

  testWidgets('thay cả ngăn xếp bằng trang khác ⇒ modal vẫn ở trên cùng', (tester) async {
    await open(tester);
    Navigator.of(Routerino.context).pushAndRemoveUntil<void>(
      MaterialPageRoute(builder: (_) => const Scaffold(body: Text('đang gửi'))),
      (_) => false,
    );
    await tester.pumpAndSettle();
    expect(find.text('modal khoá').hitTestable(), findsOneWidget);
  });

  testWidgets('nút Back và chạm ra ngoài không đóng modal', (tester) async {
    await open(tester);
    await tester.binding.handlePopRoute();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('modal khoá'), findsOneWidget);
  });
}
