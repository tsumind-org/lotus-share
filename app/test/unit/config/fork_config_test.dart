// lotus-share: mọi địa chỉ mặc định của bản fork phải thuộc hệ sinh thái TsuMIND.
import 'package:localsend_app/config/fork_config.dart';
import 'package:test/test.dart';

bool _isTsuMind(Uri uri) {
  final host = uri.host;
  if (host == 'tsumind.com' || host.endsWith('.tsumind.com')) {
    return true;
  }
  // D-18 (30/11/2026): org GitHub đổi tên tsudev-org -> tsumind-org.
  return host == 'github.com' && uri.pathSegments.isNotEmpty && uri.pathSegments.first == 'tsumind-org';
}

void main() {
  test('kênh ủng hộ chỉ trỏ về hệ TsuMIND qua HTTPS', () {
    for (final link in forkSupportLinks) {
      final uri = Uri.parse(link.url);
      expect(uri.scheme, 'https', reason: link.url);
      expect(_isTsuMind(uri), isTrue, reason: link.url);
    }
  });

  test('liên kết sản phẩm không phụ thuộc localsend.org', () {
    for (final url in [forkHomepageUrl, forkPrivacyUrl, forkRepositoryUrl, forkReleasesUrl, forkEcosystemUrl]) {
      expect(_isTsuMind(Uri.parse(url)), isTrue, reason: url);
    }
  });

  test('không ghim máy chủ tín hiệu/STUN internet (ADR-0008: chỉ E1-E5, WebRTC cần ADR E5)', () {
    expect(forkDefaultSignalingServers, isEmpty);
    expect(forkDefaultStunServers, isEmpty);
  });
}
