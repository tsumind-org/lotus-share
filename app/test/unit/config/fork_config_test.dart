// lotus-share: mọi địa chỉ mặc định của bản fork phải thuộc hệ sinh thái TsuMIND, trên website (không GitHub của hệ -
// PRODUCT_POLICY 3.10, ADR-0036, HD-0220).
import 'package:localsend_app/config/fork_config.dart';
import 'package:test/test.dart';

/// Địa chỉ được mở ra ngoài app: chỉ `tsumind.com` và `*.tsumind.com` qua HTTPS. `github.com` (kể cả `/tsumind-org`) bị từ chối.
bool _isTsuMind(Uri uri) {
  final host = uri.host;
  return uri.scheme == 'https' && (host == 'tsumind.com' || host.endsWith('.tsumind.com'));
}

void main() {
  test('kênh ủng hộ chỉ trỏ về hệ TsuMIND qua HTTPS', () {
    for (final link in forkSupportLinks) {
      expect(_isTsuMind(Uri.parse(link.url)), isTrue, reason: link.url);
    }
  });

  test('liên kết sản phẩm không phụ thuộc localsend.org', () {
    for (final url in [forkHomepageUrl, forkPrivacyUrl, forkEcosystemUrl, forkSupportPageUrl]) {
      expect(_isTsuMind(Uri.parse(url)), isTrue, reason: url);
    }
  });

  test('GitHub của hệ không còn là đích mở ngoài app (HD-0220: ca này đổi từ Đạt sang Trượt)', () {
    for (final url in [
      'https://github.com/tsumind-org/lotus-share',
      'https://github.com/tsumind-org/lotus-share/releases/latest',
      'https://github.com/tsumind-org',
      'https://tsumind.com.evil.example/x',
      'http://lotus.tsumind.com/',
    ]) {
      expect(_isTsuMind(Uri.parse(url)), isFalse, reason: url);
    }
  });

  test('không ghim máy chủ tín hiệu/STUN internet (ADR-0008: chỉ E1-E5, WebRTC cần ADR E5)', () {
    expect(forkDefaultSignalingServers, isEmpty);
    expect(forkDefaultStunServers, isEmpty);
  });
}
