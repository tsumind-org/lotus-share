import 'dart:io';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:localsend_app/config/fork_config.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_app/util/native/cmd_helper.dart';
import 'package:localsend_app/util/native/macos_channel.dart' as macos_channel;
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:localsend_app/widget/custom_icon_button.dart';
import 'package:localsend_app/widget/dialogs/not_available_on_platform_dialog.dart';
import 'package:localsend_app/widget/responsive_list_view.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:system_settings_2/system_settings_2.dart';

class TroubleshootPage extends StatelessWidget {
  const TroubleshootPage();

  @override
  Widget build(BuildContext context) {
    final settings = context.ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(t.troubleshootPage.title),
      ),
      body: ResponsiveListView(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 30),
        children: [
          Text(t.troubleshootPage.subTitle, textAlign: TextAlign.center),
          const SizedBox(height: 5),
          if (checkPlatformIsDesktop())
            _TroubleshootItem(
              symptomText: t.troubleshootPage.firewall.symptom,
              solutionText: t.troubleshootPage.firewall.solution(port: settings.port),
              primaryButton: _FixButton(
                label: t.troubleshootPage.fixButton,
                onTapMap: {
                  TargetPlatform.windows: _CommandFixAction(
                    commands: [
                      'netsh advfirewall firewall add rule name="$forkProductName" dir=in action=allow protocol=TCP localport=${settings.port}',
                      'netsh advfirewall firewall add rule name="$forkProductName" dir=in action=allow protocol=UDP localport=${settings.port}',
                    ],
                  ),
                  // lotus-share: Linux - mở cổng trên ufw (Ubuntu, Mint) và firewalld (Fedora, openSUSE) nếu đang bật.
                  TargetPlatform.linux: _CommandFixAction(
                    commands: linuxFirewallFixCommands(settings.port),
                  ),
                },
              ),
              secondaryButton: _FixButton(
                label: t.troubleshootPage.firewall.openFirewall,
                onTapMap: {
                  TargetPlatform.windows: _NativeFixAction(openWindowsFirewallSettings),
                  TargetPlatform.macOS: _NativeFixAction(() => macos_channel.openFirewallSettings()),
                },
              ),
            ),
          if (checkPlatform([TargetPlatform.iOS]))
            _TroubleshootItem(
              symptomText: t.lotus.localNetworkIos.symptom,
              solutionText: t.lotus.localNetworkIos.solution,
              primaryButton: _FixButton(
                label: t.lotus.localNetworkIos.openSettings,
                onTapMap: {TargetPlatform.iOS: _NativeFixAction(SystemSettings.app)},
              ),
            ),
          _TroubleshootItem(
            symptomText: t.troubleshootPage.noDiscovery.symptom,
            solutionText: t.troubleshootPage.noDiscovery.solution,
          ),
          _TroubleshootItem(
            symptomText: t.troubleshootPage.noConnection.symptom,
            solutionText: t.troubleshootPage.noConnection.solution,
          ),
        ],
      ),
    );
  }
}

class _TroubleshootItem extends StatefulWidget {
  final String symptomText;
  final String solutionText;
  final _FixButton? primaryButton;
  final _FixButton? secondaryButton;

  const _TroubleshootItem({
    required this.symptomText,
    required this.solutionText,
    this.primaryButton,
    this.secondaryButton,
  });

  @override
  State<_TroubleshootItem> createState() => _TroubleshootItemState();
}

class _TroubleshootItemState extends State<_TroubleshootItem> {
  bool _showCommands = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 15),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.symptomText, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              Text(t.troubleshootPage.solution),
              Text(widget.solutionText),
              if (widget.primaryButton?.onTap != null || widget.secondaryButton?.onTap != null) ...[
                const SizedBox(height: 10),
                Wrap(
                  runSpacing: 10,
                  children: [
                    if (widget.primaryButton?.onTap != null) widget.primaryButton!,
                    if (widget.secondaryButton?.onTap != null) ...[
                      if (widget.primaryButton?.onTap != null) const SizedBox(width: 10),
                      widget.secondaryButton!,
                    ],
                    if (widget.primaryButton?.onTap?.commands != null) ...[
                      const SizedBox(width: 10),
                      CustomIconButton(
                        onPressed: () {
                          setState(() => _showCommands = !_showCommands);
                        },
                        child: const Icon(Icons.info),
                      ),
                    ],
                  ],
                ),
                AnimatedCrossFade(
                  crossFadeState: _showCommands ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 200),
                  firstChild: Container(),
                  secondChild: SelectionArea(
                    child: Column(
                      children: [
                        ...?widget.primaryButton?.onTap?.commands?.map((cmd) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(cmd, style: const TextStyle(fontFamily: 'RobotoMono')),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FixButton extends StatelessWidget {
  final String label;
  final Map<TargetPlatform, _FixAction> onTapMap;
  final _FixAction? onTap;

  _FixButton({
    required this.label,
    required this.onTapMap,
  }) : onTap = onTapMap[defaultTargetPlatform];

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
      onPressed: () async {
        if (onTap != null) {
          onTap!.runFix();
        } else {
          await showDialog(
            context: context,
            builder: (_) => NotAvailableOnPlatformDialog(platforms: onTapMap.keys.toList()),
          );
        }
      },
      child: Text(label),
    );
  }
}

abstract class _FixAction {
  void runFix();

  List<String>? get commands;
}

/// Chạy [commands] với quyền quản trị.
class _CommandFixAction extends _FixAction {
  @override
  final List<String> commands;

  _CommandFixAction({
    required this.commands,
  });

  @override
  void runFix() async {
    if (checkPlatform([TargetPlatform.windows])) {
      await runWindowsCommandAsAdmin(commands);
    } else if (checkPlatform([TargetPlatform.linux])) {
      // lotus-share: pkexec hiện hộp thoại mật khẩu của hệ thống (polkit).
      await Process.run('pkexec', ['sh', '-c', commands.join('\n')]);
    } else {
      throw 'Admin privileges are only implemented on Windows and Linux.';
    }
  }
}

class _NativeFixAction extends _FixAction {
  final Future<void> Function() action;

  _NativeFixAction(this.action);

  @override
  List<String>? get commands => null;

  @override
  void runFix() async {
    await action();
  }
}

/// lotus-share: lệnh mở cổng [port] (TCP + UDP) trên tường lửa Linux đang bật. Bỏ qua tường lửa không cài/không bật.
@visibleForTesting
List<String> linuxFirewallFixCommands(int port) {
  return [
    'if command -v ufw >/dev/null 2>&1 && ufw status | grep -q "Status: active"; then ufw allow $port/tcp comment "$forkProductName"; ufw allow $port/udp comment "$forkProductName"; fi',
    'if command -v firewall-cmd >/dev/null 2>&1 && firewall-cmd --state >/dev/null 2>&1; then firewall-cmd --permanent --add-port=$port/tcp --add-port=$port/udp && firewall-cmd --reload; fi',
  ];
}
