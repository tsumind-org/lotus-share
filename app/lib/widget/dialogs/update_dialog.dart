import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/pages/home_page.dart';
import 'package:localsend_app/pages/home_page_controller.dart';
import 'package:localsend_app/pages/settings_backup_page.dart';
import 'package:localsend_app/provider/app_lock_provider.dart';
import 'package:localsend_app/provider/file_transfer_provider.dart';
import 'package:localsend_app/provider/network/send_provider.dart';
import 'package:localsend_app/provider/network/server/server_provider.dart';
import 'package:localsend_app/provider/persistence_provider.dart';
import 'package:localsend_app/provider/version_provider.dart';
import 'package:localsend_app/util/app_lock.dart';
import 'package:localsend_app/util/link_policy.dart';
import 'package:localsend_app/util/native/android_installer.dart';
import 'package:localsend_app/util/native/app_signature.dart';
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:localsend_app/util/native/update_badge.dart';
import 'package:localsend_app/util/update_channel.dart';
import 'package:localsend_app/util/update_check.dart';
import 'package:localsend_app/util/update_flow.dart';
import 'package:localsend_app/util/update_gate.dart';
import 'package:localsend_app/widget/dialogs/old_app_dialog.dart';
import 'package:localsend_app/widget/dialogs/open_external_dialog.dart';
import 'package:localsend_app/widget/dialogs/persistent_dialog.dart';
import 'package:localsend_app/widget/dialogs/unofficial_dialog.dart';
import 'package:localsend_isolates/model/session_status.dart';
import 'package:localsend_isolates/rust/api/update.dart' show cleanUpdateCache, evaluateVersionManifest, refreshVersionManifest;
import 'package:localsend_isolates/util/file_size_helper.dart';
import 'package:logging/logging.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';

final _logger = Logger('UpdateDialog');

/// lotus-share: cổng phiên bản khi mở ứng dụng + cập nhật một chạm (ADR-0004, APP_INTEGRITY.md 2.2/2.7/2.7.2).
///
/// 1. Bản Android phát hành ký bằng chứng thư khác chứng thư ghim ⇒ modal "Phiên bản không chính thức" (HD-0211).
/// 2. Lần mở đầu sau khi cập nhật: xoá gói còn sót, mở lại đúng tab đang dùng lúc bấm Cập nhật ngay (đúng một lần).
/// 3. [UpdateGate]: bản kê chung có chữ ký cho biết có bản mới ⇒ dừng mọi chức năng ([lockApp]) và hiện modal không bỏ qua được.
Future<void> runUpdateCheck(Ref ref) async {
  // Bản debug/profile ký bằng khoá gỡ lỗi: không phải bản phát hành nên không kiểm.
  if (kReleaseMode && checkPlatform([TargetPlatform.android])) {
    final blocked = await blockIfUnofficial(
      read: readAppSignatureAndroid,
      onUnofficial: () => lockApp(ref),
    );
    if (blocked) {
      return;
    }
  }
  final persistence = ref.read(persistenceProvider);
  final VersionData version;
  try {
    version = await ref.future(versionProvider);
  } catch (e) {
    _logger.warning('Could not read app version', e);
    return;
  }
  final incomplete = await _afterUpdate(ref, releaseBuild(int.tryParse(version.buildNumber)));
  final env = await detectUpdateEnvironment();

  if (checkPlatform([TargetPlatform.android])) {
    unawaited(_remindOldApp(ref));
  }

  await UpdateGate(
    loadCached: persistence.getVersionManifest,
    save: persistence.setVersionManifest,
    evaluate: (manifest) => evaluateVersionManifest(
      manifest: manifest,
      channel: env.channel.manifestChannel,
      platform: Platform.operatingSystem,
      current: version.version,
    ),
    refresh: (cached) => refreshVersionManifest(cached: cached),
    onBadge: (level) => applyUpdateBadge(ref, level),
    transferProgress: () {
      final receiving = ref.read(serverProvider)?.session;
      return transferProgressOf([
        if (receiving != null) (receiving.sessionId, receiving.status),
        for (final s in ref.read(sendProvider).values) (s.sessionId, s.status),
      ], ref.notifier(fileTransferProvider));
    },
    canRemind: () => !_transferActive(ref),
    loadLastReminder: persistence.getLastUpdateReminder,
    saveLastReminder: persistence.setLastUpdateReminder,
    onRemind: (latest) async {
      final context = Routerino.navigatorKey.currentContext;
      if (context != null && context.mounted) {
        await showDialog<void>(
          context: context,
          builder: (_) => UpdateReminderDialog(current: version.version, latest: latest),
        );
      }
    },
    onPendingLock: () => ref.notifier(serverProvider).declineNewSessions(),
    onLock: (latest) async {
      _logger.warning('App version ${version.version} is outdated, blocking.');
      await lockApp(ref);
      await _showUpdateDialog(ref, env: env, current: version.version, latest: latest, incomplete: incomplete);
    },
  ).start();
}

/// Nhắc gỡ bản mang tên gói cũ, sau khi cổng phiên bản đã kịp xét bản kê đã lưu và lời hỏi quyền lúc mở app đã xong.
Future<void> _remindOldApp(Ref ref) async {
  await Future<void>.delayed(const Duration(seconds: 3));
  final persistence = ref.read(persistenceProvider);
  await remindOldApp(
    alreadyShown: persistence.isOldAppReminderShown,
    markShown: persistence.setOldAppReminderShown,
    canShow: () => !ref.read(appLockProvider) && !_transferActive(ref),
  );
}

/// Trả `true` khi lần cập nhật trước chưa hoàn tất (vẫn là bản cũ).
Future<bool> _afterUpdate(Ref ref, int? currentBuild) async {
  try {
    final dir = await updateCacheDir();
    if (dir != null) {
      await cleanUpdateCache(dir: dir);
    }
  } catch (e) {
    _logger.warning('Could not clean update cache', e);
  }
  final resume = await ref.read(persistenceProvider).takeUpdateResume();
  final tabName = decodeUpdateResume(resume, currentBuild: currentBuild);
  final tab = HomeTab.values.where((t) => t.name == tabName).firstOrNull;
  if (tab != null && tab != HomeTab.receive) {
    try {
      ref.redux(homePageControllerProvider).dispatch(ChangeTabAction(tab));
    } catch (e) {
      _logger.warning('Could not restore tab after update', e);
    }
  }
  return isUpdateIncomplete(resume, currentBuild: currentBuild);
}

Future<void> _showUpdateDialog(
  Ref ref, {
  required UpdateEnvironment env,
  required String current,
  required ValueListenable<String> latest,
  required bool incomplete,
}) async {
  await showPersistentDialog(
    (_) => ValueListenableBuilder(
      valueListenable: latest,
      // Khoá theo phiên bản: bản kê chỉ tới bản khác thì dựng lại luồng tải cho đúng bản đó.
      builder: (modalContext, latest, _) => UpdateDialog(
        key: ValueKey(latest),
        current: current,
        latest: latest,
        previousIncomplete: incomplete,
        channel: env.channel,
        createFlow: !env.channel.isAutomatic
            ? null
            : () => UpdateFlow(
                channel: env.channel,
                backend: RustUpdateBackend(
                  env: env,
                  latest: latest,
                  current: current,
                  exitApp: () => _exitForUpdate(ref),
                ),
                beforeInstall: ({required newApp}) => _beforeInstall(modalContext, ref, buildOfVersion(latest), newApp: newApp),
                // App còn chạy mà cài không xong (huỷ, lỗi): bỏ dấu, lần mở sau không báo "chưa hoàn tất" sai.
                onInstallAborted: () => ref.read(persistenceProvider).takeUpdateResume(),
              ),
      ),
    ),
  );
}

bool _transferActive(Ref ref) {
  bool active(SessionStatus s) => s == SessionStatus.waiting || s == SessionStatus.sending;
  final receiving = ref.read(serverProvider)?.session;
  return (receiving != null && active(receiving.status)) || ref.read(sendProvider).values.any((s) => active(s.status));
}

/// Trước khi cài (ADR-0004 mục 2.7): đang gửi/nhận tệp thì hỏi; lưu tab đang mở để bản mới mở lại đúng chỗ.
Future<bool> _beforeInstall(BuildContext context, Ref ref, int? targetBuild, {required bool newApp}) async {
  if (_transferActive(ref) && context.mounted) {
    final strings = t.lotus.updateFlow;
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.transferTitle),
        content: Text(strings.transferBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(strings.transferWait)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(strings.transferUpdate)),
        ],
      ),
    );
    if (go != true) {
      return false;
    }
  }
  if (newApp) {
    return true; // app này không bị thay: không có gì để mở lại
  }
  if (checkPlatform([TargetPlatform.android])) {
    // Android 14+ chặn tự mở lại app sau khi cài: thông báo "chạm để mở lại" là đường duy nhất - xin quyền khi app còn ở trên cùng.
    try {
      await Permission.notification.request();
    } catch (e) {
      _logger.warning('Could not request notification permission', e);
    }
  }
  try {
    if (targetBuild != null) {
      final tab = ref.read(homePageControllerProvider).currentTab;
      await ref.read(persistenceProvider).setUpdateResume(encodeUpdateResume(tabName: tab.name, targetBuild: targetBuild));
    }
  } catch (e) {
    _logger.warning('Could not save screen before update', e);
  }
  return true;
}

/// Windows: bộ cài/Scoop đã nhận việc ⇒ dừng máy chủ nhận tệp rồi thoát để tệp chương trình được thay; bộ cài mở lại app.
Future<void> _exitForUpdate(Ref ref) async {
  try {
    // Có hạn: bộ cài đã chạy, app không được treo lại vì máy chủ chậm dừng.
    await ref.notifier(serverProvider).stopServer().timeout(const Duration(seconds: 3));
  } catch (e) {
    _logger.warning('Could not stop server before update', e);
  }
  exit(0);
}

/// iPhone: lời nhắc có bản mới, đóng được (APP_INTEGRITY.md 2.2.2). Nền tảng khác MUST NOT dùng: có bản mới là khoá.
class UpdateReminderDialog extends StatelessWidget {
  final String current;
  final String latest;

  const UpdateReminderDialog({required this.current, required this.latest, super.key});

  @override
  Widget build(BuildContext context) {
    final strings = t.lotus.updateAvailable;
    return AlertDialog(
      scrollable: true,
      icon: const Icon(Icons.system_update),
      title: Text(strings.title(latest: latest)),
      content: Text(strings.body(current: current)),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.later)),
        FilledButton(
          onPressed: () async {
            Navigator.of(context).pop();
            await openUpdatePage(updateDownloadUrl, store: appStoreLink());
          },
          child: Text(strings.update),
        ),
      ],
    );
  }
}

/// Modal cập nhật trong vùng giao diện của app (HD-0203: không toàn màn, không luôn-trên-cùng; cửa sổ vẫn thu nhỏ/ẩn được).
///
/// Không có Để sau (APP_INTEGRITY I2); Back trên Android đưa app về nền. Kênh tự cập nhật
/// ([createFlow] khác `null`): Cập nhật ngay ⇒ tải (%, Hủy) ⇒ cài ⇒ app tự mở lại; lỗi ⇒ một câu + Thử lại + Tải thủ công.
class UpdateDialog extends StatefulWidget {
  final String current;
  final String latest;
  final UpdateChannel channel;
  final UpdateFlow Function()? createFlow;

  /// Lần cập nhật trước chưa hoàn tất: báo một câu.
  final bool previousIncomplete;

  const UpdateDialog({
    required this.current,
    required this.latest,
    required this.channel,
    required this.createFlow,
    this.previousIncomplete = false,
    super.key,
  });

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  UpdateFlow? _flow;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    _flow = widget.createFlow?.call()?..addListener(_changed);
    unawaited(_flow?.detectNewApp());
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_flow?.detectNewApp()));
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _lifecycle?.dispose();
    // Rời modal luôn huỷ lượt tải (FRB không tự huỷ future Rust) và thả gói đang giữ.
    _flow?.removeListener(_changed);
    _flow?.dispose();
    super.dispose();
  }

  String _failureText(UpdateFailure f) {
    final s = t.lotus.updateFlow;
    return switch (f) {
      UpdateFailure.network => s.errorNetwork,
      UpdateFailure.integrity => s.errorIntegrity,
      UpdateFailure.notNewer => s.errorNotNewer,
      UpdateFailure.unsupported => s.errorUnsupported,
      UpdateFailure.storage => s.errorStorage,
      UpdateFailure.busy => s.errorBusy,
      UpdateFailure.installCancelled => s.errorInstallCancelled,
      UpdateFailure.installFailed => s.errorInstallFailed,
    };
  }

  String _installingText() {
    final s = t.lotus.updateFlow;
    if (_flow?.installsNewApp ?? false) {
      return s.installingNewApp;
    }
    return switch (widget.channel) {
      UpdateChannel.scoop => s.installingScoop,
      UpdateChannel.androidApk => s.installingAndroid,
      _ => s.installingWindows,
    };
  }

  @override
  Widget build(BuildContext context) {
    final flow = _flow;
    final phase = flow?.phase ?? UpdatePhase.idle;
    final strings = t.lotus.updateFlow;
    final body = t.lotus.updateRequired.body(current: widget.current, latest: widget.latest);

    final manualButton = TextButton(
      onPressed: () async => openExternal(context, updateDownloadUrl, destination: t.lotus.openExternal.download),
      child: Text(strings.manual),
    );
    // Modal khoá không giam dữ liệu (APP_INTEGRITY I6).
    final exportButton = TextButton(onPressed: () async => exportSettingsBackup(context), child: Text(t.lotus.updateRequired.export));
    final List<Widget> actions;
    switch (phase) {
      case UpdatePhase.idle:
        actions = [
          if (!checkPlatform([TargetPlatform.iOS])) TextButton(onPressed: _exitApp, child: Text(t.lotus.updateRequired.exit)),
          exportButton,
          if (flow != null) ...[
            manualButton,
            FilledButton(onPressed: flow.start, child: Text(strings.updateNow)),
          ] else
            FilledButton(
              onPressed: () async => openUpdatePage(updateDownloadUrl, store: widget.channel == UpdateChannel.appStore ? appStoreLink() : null),
              child: Text(widget.channel == UpdateChannel.appStore ? t.lotus.updateAvailable.update : t.lotus.updateRequired.download),
            ),
        ];
      case UpdatePhase.downloading:
        actions = [TextButton(onPressed: flow!.cancel, child: Text(t.general.cancel))];
      case UpdatePhase.confirmNewApp:
        actions = [
          exportButton,
          manualButton,
          FilledButton(onPressed: flow!.start, child: Text(strings.newAppInstall)),
        ];
      case UpdatePhase.newAppInstalled:
        actions = [
          exportButton,
          manualButton,
          TextButton(onPressed: () async => openOwnAppDetailsAndroid(), child: Text(strings.newAppRemoveOld)),
          FilledButton(onPressed: flow!.openNewApp, child: Text(strings.newAppOpen)),
        ];
      case UpdatePhase.installing:
        actions = [
          if (flow!.canRetryInstall) ...[
            manualButton,
            FilledButton(onPressed: flow.start, child: Text(strings.retry)),
          ],
        ];
      case UpdatePhase.failed:
        actions = [
          exportButton,
          manualButton,
          FilledButton(onPressed: flow!.start, child: Text(strings.retry)),
        ];
    }

    return PopScope(
      // Back không đóng modal. Android: Back đưa app về nền (HD-0203).
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && checkPlatform([TargetPlatform.android])) {
          await moveAppToBackAndroid();
        }
      },
      child: AlertDialog(
        scrollable: true,
        icon: const Icon(Icons.system_update),
        title: Text(t.lotus.updateRequired.title),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(switch (phase) {
                UpdatePhase.confirmNewApp => strings.newAppConfirm,
                UpdatePhase.newAppInstalled => strings.newAppInstalled,
                _ => body,
              }),
              if (phase == UpdatePhase.idle && widget.previousIncomplete) ...[
                const SizedBox(height: 16),
                Text(strings.previousIncomplete),
              ],
              if (phase == UpdatePhase.downloading) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(value: flow!.fraction),
                const SizedBox(height: 8),
                Text(
                  flow.total > 0
                      ? strings.downloading(
                          percent: ((flow.fraction ?? 0) * 100).floor(),
                          received: flow.received.asReadableFileSize,
                          total: flow.total.asReadableFileSize,
                        )
                      : strings.preparing,
                ),
              ],
              if (phase == UpdatePhase.installing) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
                const SizedBox(height: 8),
                Text(_installingText()),
              ],
              if (phase == UpdatePhase.failed && flow?.failure != null) ...[
                const SizedBox(height: 16),
                Text(_failureText(flow!.failure!), style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ],
          ),
        ),
        actions: actions,
      ),
    );
  }

  Future<void> _exitApp() async {
    if (checkPlatformIsDesktop()) {
      exit(0);
    }
    await SystemNavigator.pop();
  }
}
