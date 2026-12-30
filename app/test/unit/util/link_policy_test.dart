// lotus-share: bảng ca danh sách trắng (mẫu UNG_HO_VA_MO_NGOAI_APP mục 3 điểm 9, HD-0101) + liên kết do thiết bị khác gửi (ADR 0006).
import 'dart:io';

import 'package:localsend_app/util/link_policy.dart';
import 'package:test/test.dart';

/// Sai cú pháp: trượt ở cả hai hàm.
const _malformed = [
  'http://tsumind.com/',
  'https://user@tsumind.com/',
  'https://@tsumind.com/',
  'https://:@tsumind.com/',
  'https://tsumind.com./',
  r'https://tsumind.com\@evil.vn/',
  'https://%74sumind.com/',
  'https://xn--tsumnd-x.com/',
  'https://a.xn--tsumnd-x.com/',
  'https://tsumínd.com/',
  'https://tsumind.com/ a',
  'https:///tsumind.com/',
  'https:tsumind.com',
  'https://',
  'https://tsumind.com:abc/',
  'https://x.tsumind.com:99999999999999999999/',
  'https://x.tsumind.com:65536/',
  'https://evil;.tsumind.com/',
  'https://a_b.tsumind.com/',
  'https://[::1]/',
  'https://[v1.x]/',
  '//tsumind.com/',
  'javascript:alert(1)',
  'intent://tsumind.com/#Intent;scheme=https;end',
  'file:///C:/Windows/System32/calc.exe',
  'data:text/html,x',
  'ms-msdt:/id',
  'market://details?id=com.tsumind.lotusshare',
  '',
];

/// Đúng cú pháp nhưng ngoài hệ TsuMIND: chỉ trượt ở lối ra của app.
const _outside = [
  'https://tsumind.com.evil.vn/',
  'https://eviltsumind.com/',
  'https://tsumind.com:8443/',
  'https://github.com/tsumind-org/lotus-share',
  'https://github.com/tsumind-org/../khac/x',
  'https://github.com.evil.vn/tsumind-org/',
  'https://play.google.com/store/apps/details?id=com.tsumind.lotusshare',
  'https://example.com/?next=https://tsumind.com/',
  'https://192.168.1.1:8443/',
];

void main() {
  test('lối ra của app: qua và mở chuỗi tuần tự hoá lại', () {
    final cases = {
      'https://tsumind.com/apps?app=x': 'https://tsumind.com/apps?app=x',
      'HTTPS://TSUMIND.COM/': 'https://tsumind.com/',
      'https://lotus.tsumind.com/download/': 'https://lotus.tsumind.com/download/',
      'https://tsumind.com:443/': 'https://tsumind.com/',
      'https://tsumind.com/a%20b': 'https://tsumind.com/a%20b',
    };
    for (final e in cases.entries) {
      expect(allowedAppLink(e.key)?.toString(), e.value, reason: e.key);
    }
  });

  test('lối ra của app: trượt', () {
    for (final url in _malformed.followedBy(_outside).followedBy(['https://tsumind.com/\n'])) {
      expect(allowedAppLink(url), isNull, reason: url);
    }
  });

  test('liên kết thiết bị khác gửi: mọi tên miền https, cú pháp sai vẫn trượt', () {
    for (final url in _outside) {
      expect(receivedLink(url), isNotNull, reason: url);
    }
    expect(receivedLink('  https://example.com/a?b=c#d\n')?.toString(), 'https://example.com/a?b=c#d');
    for (final url in _malformed) {
      expect(receivedLink(url), isNull, reason: url);
    }
    expect(receivedLink('xem https://example.com/'), isNull);
  });

  test('trang App Store: chỉ dựng từ mã số', () {
    expect(appStoreLink(id: '123456789').toString(), 'https://apps.apple.com/app/id123456789');
    for (final id in ['', ' 1', '1/../x', '1?x=y', 'id1', '１２']) {
      expect(appStoreLink(id: id), isNull, reason: id);
    }
  });

  test('nhật ký chỉ có scheme + host', () {
    expect(linkForLog('https://example.com/bi-mat?token=x'), 'https://example.com');
    expect(linkForLog('https://${'a' * 300}.com/').length, 100);
  });

  test('cả app chỉ một nơi gọi url_launcher', () {
    final users = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && f.readAsStringSync().contains('package:url_launcher'))
        .map((f) => f.path.replaceAll(r'\', '/'))
        .toList();
    expect(users, ['lib/widget/dialogs/open_external_dialog.dart']);
  });
}
