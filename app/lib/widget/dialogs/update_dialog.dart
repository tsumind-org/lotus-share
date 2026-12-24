import 'dart:io';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/pages/home_page.dart';
import 'package:localsend_app/pages/home_page_controller.dart';
import 'package:localsend_app/pages/settings_backup_page.dart';
import 'package:localsend_app/provider/network/send_provider.dart';
import 'package:localsend_app/provider/network/server/server_provider.dart';
import 'package:localsend_app/provider/persistence_provider.dart';
import 'package:localsend_app/provider/version_provider.dart';
import 'package:localsend_app/util/native/android_installer.dart';
import 'package:localsend_app/util/native/app_signature.dart';
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:localsend_app/util/native/update_badge.dart';
import 'package:localsend_app/util/update_channel.dart';
import 'package:localsend_app/util/update_check.dart';
import 'package:localsend_app/util/update_flow.dart';
import 'package:localsend_app/widget/dialogs/open_external_dialog.dart';
import 'package:localsend_app/widget/dialogs/unofficial_dialog.dart';
import 'package:localsend_isolates/model/session_status.dart';
import 'package:localsend_isolates/rust/api/update.dart' show cleanUpdateCache;
import 'package:localsend_isolates/util/file_size_helper.dart';
import 'package:logging/logging.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:refena_flutter/refena_flutter.dart';

final _logger = Logger('UpdateDialog');

/// lotus-share: kiểm tra phiên bản khi mở ứng dụng + cập nhật một chạm (ADR-0004, APP_INTEGRITY.md 2.2/2.7/2.7.2).
///
/// 1. Lần mở đầu sau khi cập nhật: xoá gói còn sót, mở lại đúng tab đang dùng lúc bấm Cập nhật ngay (đúng một lần).
/// 2. Bản đang dùng thấp hơn mức tối thiểu đã lưu từ lần trước: chặn ngay, kể cả khi không có Internet.
/// 3. Tải `phien-ban.json` ở nền: thấp hơn mức tối thiểu thì dừng máy chủ nhận tệp và hiện modal không bỏ qua được;
///    chỉ có bản mới hơn thì hiện modal bỏ qua được (mỗi bản mới một lần).
/// Không tải được tệp: ứng dụng chạy bình thường.
/// Trước cả bốn bước: bản Android phát hành ký bằng chứng thư khác chứng thư ghim ⇒ modal "Phiên bản không chính thức" (HD-0211).
Future<void> runUpdateCheck(BuildContext context, Ref ref) async {
  // Bản debug/profile ký bằng khoá gỡ lỗi: không phải bản phát hành nên không kiểm.
  if (kReleaseMode && checkPlatform([TargetPlatform.android])) {
    final blocked = await blockIfUnofficial(
      context,
      read: readAppSignatureAndroid,
      onUnofficial: () => _stopServer(ref),
    );
    if (blocked || !context.mounted) {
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
  final currentBuild = releaseBuild(int.tryParse(version.buildNumber));

  final incomplete = await _afterUpdate(ref, currentBuild);
  if (!context.mounted) {
    return;
  }

  if (decideUpdate(currentBuild: currentBuild, minimumBuild: persistence.getUpdateMinimumBuild(), latestBuild: null) == UpdateDecision.required) {
    // Ngoại tuyến nhưng mức tối thiểu đã lưu cho biết chắc có bản mới hơn; không biết chậm mấy bản ⇒ vàng.
    await applyUpdateBadge(ref, UpdateBadgeLevel.warning);
    if (!context.mounted) {
      return;
    }
    await _block(context, ref, version.version, null, incomplete: incomplete);
    return;
  }

  final manifest = await fetchUpdateManifest();
  if (manifest == null || !context.mounted) {
    return;
  }
  await persistence.raiseUpdateMinimumBuild(manifest.minimumBuild);
  // Huy hiệu dùng đúng lượt tải này (không thêm lượt mạng); k = 0 gỡ huy hiệu sau khi đã cập nhật.
  await applyUpdateBadge(ref, updateBadgeLevel(currentBuild: currentBuild, manifest: manifest));
  if (!context.mounted) {
    return;
  }

  switch (decideUpdate(currentBuild: currentBuild, minimumBuild: manifest.minimumBuild, latestBuild: manifest.latestBuild)) {
    case UpdateDecision.required:
      await _block(context, ref, version.version, manifest, incomplete: incomplete);
    case UpdateDecision.optional:
      if (persistence.getUpdateDismissedBuild() == manifest.latestBuild) {
        return;
      }
      final later = await _showUpdateDialog(context, ref, current: version.version, manifest: manifest, required: false, incomplete: incomplete);
      if (later == true) {
        await persistence.setUpdateDismissedBuild(manifest.latestBuild);
      }
    case UpdateDecision.upToDate:
      break;
  }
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

Future<void> _block(BuildContext context, Ref ref, String current, UpdateManifest? manifest, {required bool incomplete}) async {
  _logger.warning('App version $current is below the minimum supported version, blocking.');
  // Bản quá cũ không còn nói cùng giao thức: không nhận tệp nữa.
  await _stopServer(ref);
  if (!context.mounted) {
    return;
  }
  await _showUpdateDialog(context, ref, current: current, manifest: manifest, required: true, incomplete: incomplete);
}

/// Trả `true` khi người dùng bấm Để sau.
Future<bool?> _showUpdateDialog(
  BuildContext context,
  Ref ref, {
  required String current,
  required UpdateManifest? manifest,
  required bool required,
  required bool incomplete,
}) async {
  // Không biết bản mới nhất (chặn theo mức tối thiểu đã lưu, đang ngoại tuyến) thì không tự tải được.
  final env = manifest == null ? UpdateEnvironment.manual : await detectUpdateEnvironment();
  if (!context.mounted) {
    return null;
  }
  return showDialog<bool>(
    context: context,
    barrierDismissible: !required,
    builder: (_) => UpdateDialog(
      required: required,
      current: current,
      latest: manifest?.latestVersion,
      previousIncomplete: incomplete,
      channel: env.channel,
      createFlow: !env.channel.isAutomatic || manifest == null
          ? null
          : () => UpdateFlow(
              channel: env.channel,
              backend: RustUpdateBackend(
                env: env,
                latest: manifest.latestVersion,
                current: current,
                exitApp: () => _exitForUpdate(ref),
              ),
              beforeInstall: () => _beforeInstall(context, ref, manifest.latestBuild),
              // App còn chạy mà cài không xong (huỷ, lỗi): bỏ dấu, lần mở sau không báo "chưa hoàn tất" sai.
              onInstallAborted: () => ref.read(persistenceProvider).takeUpdateResume(),
            ),
    ),
  );
}

Future<void> _stopServer(Ref ref) async {
  try {
    await ref.notifier(serverProvider).stopServer();
  } catch (e) {
    _logger.warning('Could not stop server', e);
  }
}

bool _transferActive(Ref ref) {
  bool active(SessionStatus s) => s == SessionStatus.waiting || s == SessionStatus.sending;
  final receiving = ref.read(serverProvider)?.session;
  return (receiving != null && active(receiving.status)) || ref.read(sendProvider).values.any((s) => active(s.status));
}

/// Trước khi cài (ADR-0004 mục 2.7): đang gửi/nhận tệp thì hỏi; lưu tab đang mở để bản mới mở lại đúng chỗ.
Future<bool> _beforeInstall(BuildContext context, Ref ref, int targetBuild) async {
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
  if (checkPlatform([TargetPlatform.android])) {
    // Android 15+ chặn tự mở lại app sau khi cài: thông báo "chạm để mở lại" là đường duy nhất - xin quyền khi app còn ở trên cùng.
    try {
      await Permission.notification.request();
    } catch (e) {
      _logger.warning('Could not request notification permission', e);
    }
  }
  try {
    final tab = ref.read(homePageControllerProvider).currentTab;
    await ref.read(persistenceProvider).setUpdateResume(encodeUpdateResume(tabName: tab.name, targetBuild: targetBuild));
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

/// Modal cập nhật trong vùng giao diện của app (HD-0203: không toàn màn, không luôn-trên-cùng; cửa sổ vẫn thu nhỏ/ẩn được).
///
/// [required]: bản đang dùng đã ngừng hỗ trợ - không có Để sau; Back trên Android đưa app về nền. Kênh tự cập nhật
/// ([createFlow] khác `null`): Cập nhật ngay ⇒ tải (%, Hủy) ⇒ cài ⇒ app tự mở lại; lỗi ⇒ một câu + Thử lại + Tải thủ công.
class UpdateDialog extends StatefulWidget {
  final bool required;
  final String current;
  final String? latest;
  final UpdateChannel channel;
  final UpdateFlow Function()? createFlow;

  /// Lần cập nhật trước chưa hoàn tất: báo một câu.
  final bool previousIncomplete;

  const UpdateDialog({
    required this.required,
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

  @override
  void initState() {
    super.initState();
    _flow = widget.createFlow?.call()?..addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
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
    final latest = widget.latest;
    final String title;
    final String body;
    if (widget.required) {
      title = t.lotus.updateRequired.title;
      body = latest == null
          ? t.lotus.updateRequired.bodyLatest(current: widget.current)
          : t.lotus.updateRequired.body(current: widget.current, latest: latest);
    } else {
      title = t.lotus.updateAvailable.title(latest: latest ?? '');
      body = t.lotus.updateAvailable.body(current: widget.current);
    }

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
          if (widget.required && !checkPlatform([TargetPlatform.iOS])) TextButton(onPressed: _exitApp, child: Text(t.lotus.updateRequired.exit)),
          if (widget.required) exportButton,
          if (!widget.required) TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(t.lotus.updateAvailable.later)),
          if (flow != null) ...[
            manualButton,
            FilledButton(onPressed: flow.start, child: Text(strings.updateNow)),
          ] else
            FilledButton(onPressed: () async => openUpdatePage(updateDownloadUrl), child: Text(t.lotus.updateRequired.download)),
        ];
      case UpdatePhase.downloading:
        actions = [TextButton(onPressed: flow!.cancel, child: Text(t.general.cancel))];
      case UpdatePhase.installing:
        actions = [
          if (flow!.canRetryInstall) ...[
            manualButton,
            FilledButton(onPressed: flow.start, child: Text(strings.retry)),
          ],
        ];
      case UpdatePhase.failed:
        actions = [
          if (!widget.required) TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(t.lotus.updateAvailable.later)),
          if (widget.required) exportButton,
          manualButton,
          FilledButton(onPressed: flow!.start, child: Text(strings.retry)),
        ];
    }

    final busy = phase == UpdatePhase.downloading || phase == UpdatePhase.installing;
    return PopScope(
      // Đang tải/cài hoặc bản đã ngừng hỗ trợ: Back không đóng modal. Android: Back đưa app về nền (HD-0203).
      canPop: !widget.required && !busy,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && widget.required && checkPlatform([TargetPlatform.android])) {
          await moveAppToBackAndroid();
        }
      },
      child: AlertDialog(
        icon: const Icon(Icons.system_update),
        title: Text(title),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(body),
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
