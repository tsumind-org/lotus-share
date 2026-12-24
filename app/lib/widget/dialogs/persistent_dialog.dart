// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:routerino/routerino.dart';

/// Modal khoá ứng dụng: không có cách đóng hợp lệ nào nên bị đóng thì hiện lại.
///
/// `PopScope(canPop: false)` chỉ chặn nút Back. `popUntilRoot`, `pushAndRemoveUntil` (chọn tệp xong, gửi xong, máy kia chấp nhận)
/// vẫn gỡ được modal và mở khoá ứng dụng. Trang mở đè lên (đang gửi dở) thì chạy tiếp; đóng trang đó là gặp lại modal.
/// Dùng context của Navigator gốc vì trang gọi hàm này có thể đã bị thay. Chỉ dừng khi Navigator không còn.
Future<void> showPersistentDialog(WidgetBuilder builder) async {
  while (true) {
    final context = Routerino.navigatorKey.currentContext;
    if (context == null || !context.mounted) {
      return;
    }
    await showDialog<void>(context: context, barrierDismissible: false, builder: builder);
  }
}
