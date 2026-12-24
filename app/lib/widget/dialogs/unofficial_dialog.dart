// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/pages/settings_backup_page.dart';
import 'package:localsend_app/util/native/android_installer.dart';
import 'package:localsend_app/util/native/app_signature.dart';
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:localsend_app/util/update_check.dart';
import 'package:localsend_app/widget/dialogs/open_external_dialog.dart';

/// lotus-share: modal "Phiên bản không chính thức" (APP_INTEGRITY 2.3, HD-0211).
///
/// Đọc chữ ký bằng [read]; khác `official` ⇒ gọi [onUnofficial] (dừng nhận tệp) rồi hiện modal không đóng được.
/// Trả `true` khi đã chặn - bản này không nhận cập nhật trong app (gói cập nhật ký bằng khoá ghim, cài đè sẽ bị Android từ chối).
Future<bool> blockIfUnofficial(
  BuildContext context, {
  required Future<AppSignature> Function() read,
  required Future<void> Function() onUnofficial,
}) async {
  if (await read() == AppSignature.official) {
    return false;
  }
  await onUnofficial();
  if (!context.mounted) {
    return true;
  }
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const UnofficialDialog(),
  );
  return true;
}

/// Chỉ khoá vùng giao diện của app (HD-0203): Back trên Android đưa app về nền, không đóng modal.
class UnofficialDialog extends StatelessWidget {
  const UnofficialDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = t.lotus.unofficial;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && checkPlatform([TargetPlatform.android])) {
          await moveAppToBackAndroid();
        }
      },
      child: AlertDialog(
        icon: const Icon(Icons.gpp_bad_outlined),
        title: Text(strings.title),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Text(strings.body),
        ),
        actions: [
          TextButton(onPressed: () async => exportSettingsBackup(context), child: Text(strings.export)),
          FilledButton(
            onPressed: () async => openExternal(context, updateDownloadUrl, destination: t.lotus.openExternal.download),
            child: Text(strings.download),
          ),
        ],
      ),
    );
  }
}
