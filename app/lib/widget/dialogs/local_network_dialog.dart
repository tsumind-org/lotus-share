// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:localsend_app/widget/dialogs/custom_bottom_sheet.dart';
import 'package:routerino/routerino.dart';
import 'package:system_settings_2/system_settings_2.dart';

class LocalNetworkDialog extends StatelessWidget {
  const LocalNetworkDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomBottomSheet(
      title: t.dialogs.localNetworkUnauthorized.title,
      description: checkPlatform([TargetPlatform.iOS]) ? t.lotus.localNetworkIos.denied : t.dialogs.localNetworkUnauthorized.description,
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceEvenly,
          spacing: 10,
          runSpacing: 10,
          children: [
            TextButton(
              onPressed: () => context.pop(),
              child: Text(t.general.close),
            ),
            ElevatedButton.icon(
              onPressed: () async => SystemSettings.app(),
              icon: const Icon(Icons.settings),
              label: Text(t.dialogs.localNetworkUnauthorized.gotoSettings),
            ),
          ],
        ),
      ),
    );
  }
}
