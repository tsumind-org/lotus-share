import 'package:flutter/material.dart';
import 'package:localsend_app/config/fork_config.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/pages/debug/debug_page.dart';
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:localsend_app/widget/dialogs/open_external_dialog.dart';
import 'package:localsend_app/widget/lotus_share_logo.dart';
import 'package:localsend_app/widget/responsive_list_view.dart';
import 'package:routerino/routerino.dart';

class AboutPage extends StatelessWidget {
  const AboutPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(t.aboutPage.title),
      ),
      body: ResponsiveListView(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        children: [
          const SizedBox(height: 20),
          const LotusShareLogo(withText: true, updateBadge: true),
          Text(
            t.lotus.copyright(year: DateTime.now().year),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: () async => openExternal(context, forkHomepageUrl, destination: t.lotus.openExternal.product),
              child: Text(Uri.parse(forkHomepageUrl).host),
            ),
          ),
          const SizedBox(height: 10),
          Text(t.aboutPage.description.join('\n\n')),
          const SizedBox(height: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton(
                onPressed: () async => openExternal(context, forkHomepageUrl, destination: t.lotus.openExternal.product),
                child: Text(t.lotus.homepage),
              ),
              TextButton(
                onPressed: () async => openExternal(context, forkEcosystemUrl, destination: t.lotus.openExternal.homepage),
                child: const Text(forkEcosystemHost),
              ),
              if (forkSupportEnabled && !checkPlatform([TargetPlatform.iOS]))
                TextButton.icon(
                  onPressed: () async => showSupportDialog(context),
                  icon: const Icon(Icons.favorite_border),
                  label: Text(t.settingsTab.other.donate),
                ),
              // Giấy phép Apache 2.0 + thông báo NOTICE (nghĩa vụ giấy phép, đăng ký ở config/init.dart).
              TextButton(
                onPressed: () async {
                  await context.push(() => const LicensePage());
                },
                child: Text(t.lotus.licenseNotices),
              ),
              TextButton(
                onPressed: () async {
                  await context.push(() => const DebugPage());
                },
                child: Text(t.lotus.debugging),
              ),
            ],
          ),
          const SizedBox(height: 50),
        ],
      ),
    );
  }
}
