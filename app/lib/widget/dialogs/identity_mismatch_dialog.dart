// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/widget/dialogs/error_dialog.dart';
import 'package:routerino/routerino.dart';

/// Thiết bị trả lời không phải thiết bị đã lưu (chứng chỉ khác hoặc kênh không mã hóa): không gửi.
Future<void> showIdentityMismatchDialog() async {
  await showDialog(
    context: Routerino.context,
    builder: (_) => ErrorDialog(error: t.lotus.identityMismatch),
  );
}
