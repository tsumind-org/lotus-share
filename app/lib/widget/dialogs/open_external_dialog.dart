import 'package:flutter/material.dart';
import 'package:localsend_app/config/fork_config.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/util/link_policy.dart';
import 'package:logging/logging.dart';
import 'package:url_launcher/url_launcher.dart';

final _logger = Logger('OpenExternal');

typedef LaunchExternal = Future<bool> Function(Uri uri);

Future<bool> _launch(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

/// Mở trang của hệ TsuMIND sau khi người dùng xác nhận. [destination] là tên đích trong câu "Mở ... trên ...?".
/// Địa chỉ ngoài danh sách trắng ⇒ không hiện gì, không mở.
Future<void> openExternal(
  BuildContext context,
  String url, {
  required String destination,
  LaunchExternal launch = _launch,
}) async {
  final uri = allowedAppLink(url);
  if (uri == null) {
    _logger.warning('Blocked external link: ${linkForLog(url)}');
    return;
  }
  await _confirmAndLaunch(context, uri, destination: destination, body: t.lotus.openExternal.body, launch: launch);
}

/// Mở liên kết trong tin nhắn do thiết bị khác gửi (docs/adr/0006). Trả `true` khi người dùng đồng ý mở.
Future<bool> openReceivedLink(BuildContext context, Uri uri, {LaunchExternal launch = _launch}) {
  final strings = t.lotus.openExternal;
  return _confirmAndLaunch(context, uri, destination: strings.link, body: strings.bodyReceived, launch: launch);
}

/// Nút "Tải bản mới" của modal khoá cập nhật: nằm trong luồng cập nhật nên không hỏi thêm (PRODUCT_POLICY 3.9 điểm 3), vẫn qua danh
/// sách trắng.
Future<void> openUpdatePage(String url) async {
  final uri = allowedAppLink(url);
  if (uri == null) {
    _logger.warning('Blocked update link: ${linkForLog(url)}');
    return;
  }
  await _launch(uri);
}

Future<bool> _confirmAndLaunch(
  BuildContext context,
  Uri uri, {
  required String destination,
  required String body,
  required LaunchExternal launch,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => OpenExternalDialog(uri: uri, destination: destination, body: body),
  );
  if (confirmed != true) {
    return false;
  }
  try {
    if (!await launch(uri)) {
      _logger.warning('Could not open ${linkForLog(uri.toString())}');
    }
  } catch (e) {
    _logger.warning('Could not open ${linkForLog(uri.toString())}', e);
  }
  return true;
}

/// Modal xác nhận trước khi rời app: focus ở Huỷ; Esc, nút quay lại, chạm ra ngoài = Huỷ; không có "Đừng hỏi lại".
class OpenExternalDialog extends StatelessWidget {
  final Uri uri;
  final String destination;
  final String body;

  const OpenExternalDialog({required this.uri, required this.destination, required this.body, super.key});

  @override
  Widget build(BuildContext context) {
    final strings = t.lotus.openExternal;
    final url = uri.toString();
    final hostStart = url.indexOf(uri.host, 'https://'.length);
    final hostEnd = hostStart + uri.host.length;
    return AlertDialog(
      title: Text(strings.title(destination: destination, host: uri.host)),
      scrollable: true,
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(body),
            const SizedBox(height: 16),
            SelectableText.rich(
              TextSpan(
                style: const TextStyle(fontFamily: 'monospace'),
                children: [
                  TextSpan(text: url.substring(0, hostStart)),
                  TextSpan(
                    text: uri.host,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: url.substring(hostEnd)),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(t.general.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(strings.open(destination: destination)),
        ),
      ],
    );
  }
}

/// Modal "Ủng hộ tính năng mới" (PRODUCT_POLICY 3.7). Chỉ dẫn tới trang ủng hộ của TsuMIND, không có số tài khoản, mã QR hay số tiền.
Future<void> showSupportDialog(BuildContext context, {LaunchExternal launch = _launch}) async {
  final strings = t.lotus.support;
  final open = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(strings.title),
      scrollable: true,
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text([strings.intro, strings.reason, strings.channel].join('\n\n')),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(t.general.close)),
        FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text(strings.open)),
      ],
    ),
  );
  if (open == true && context.mounted) {
    await openExternal(context, forkSupportPageUrl, destination: t.lotus.openExternal.support, launch: launch);
  }
}
