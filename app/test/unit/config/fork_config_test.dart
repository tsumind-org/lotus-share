// lotus-share: mọi địa chỉ mặc định của bản fork phải thuộc hệ sinh thái TsuMIND, trên website (không GitHub của hệ -
// PRODUCT_POLICY 3.10, ADR-0036, HD-0220).
import 'package:localsend_app/config/fork_config.dart';
import 'package:localsend_app/util/link_policy.dart';
import 'package:localsend_app/util/update_check.dart';
import 'package:test/test.dart';

void main() {
  test('mọi địa chỉ của app nằm trong danh sách trắng mở ngoài app (không localsend.org, không GitHub)', () {
    for (final url in [forkHomepageUrl, '$forkHomepageUrl/terms/', forkPrivacyUrl, forkEcosystemUrl, forkSupportPageUrl, updateDownloadUrl]) {
      expect(allowedAppLink(url), isNotNull, reason: url);
    }
  });

  test('trang ủng hộ chỉ kèm tham số app', () {
    expect(forkSupportPageUrl, 'https://tsumind.com/ung-ho?app=lotus');
  });

  test('không ghim máy chủ tín hiệu/STUN internet (ADR-0008: chỉ E1-E5, WebRTC cần ADR E5)', () {
    expect(forkDefaultSignalingServers, isEmpty);
    expect(forkDefaultStunServers, isEmpty);
  });
}
