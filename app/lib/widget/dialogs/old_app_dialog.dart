import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/pages/settings_backup_page.dart';
import 'package:localsend_app/util/native/android_installer.dart';
import 'package:logging/logging.dart';
import 'package:routerino/routerino.dart';

final _logger = Logger('OldAppDialog');

/// lotus-share: ứng dụng mang tên gói mới nhắc MỘT lần khi bản mang tên cũ còn trên máy (ADR-0004 mục 2.10).
///
/// Không cản cổng phiên bản: [canShow] sai (đang khoá) thì để lần mở sau. Đánh dấu đã nhắc ngay trước khi hiện.
Future<void> remindOldApp({
  required bool Function() alreadyShown,
  required Future<void> Function() markShown,
  required bool Function() canShow,
}) async {
  try {
    if (alreadyShown() || !await isPredecessorInstalledAndroid()) {
      return;
    }
    final context = Routerino.navigatorKey.currentContext;
    if (!canShow() || context == null || !context.mounted) {
      return;
    }
    await markShown();
    if (!canShow() || !context.mounted) {
      return;
    }
    await showDialog<void>(context: context, builder: (_) => const OldAppDialog());
  } catch (e) {
    _logger.warning('Could not check for the old app', e);
  }
}

/// Bỏ qua được. Nhập dữ liệu mở trang Sao lưu phía trên hộp thoại này; quay lại thì gỡ được bản cũ. Gỡ xong thì tự đóng.
class OldAppDialog extends StatefulWidget {
  const OldAppDialog({super.key});

  @override
  State<OldAppDialog> createState() => _OldAppDialogState();
}

class _OldAppDialogState extends State<OldAppDialog> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_closeIfRemoved()));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _closeIfRemoved() async {
    if (await isPredecessorInstalledAndroid() || !mounted) {
      return;
    }
    // Trang Sao lưu đang mở phía trên thì không đóng nhầm trang đó.
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = t.lotus.oldApp;
    return AlertDialog(
      scrollable: true,
      icon: const Icon(Icons.move_up),
      title: Text(strings.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(strings.body),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.later)),
        TextButton(onPressed: () async => openPredecessorDetailsAndroid(), child: Text(strings.remove)),
        FilledButton(
          onPressed: () async => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const SettingsBackupPage())),
          child: Text(strings.import),
        ),
      ],
    );
  }
}
