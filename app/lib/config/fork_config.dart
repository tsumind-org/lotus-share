// Cấu hình sản phẩm Lotus Share: tên hiển thị, URL, ngôn ngữ mặc định, máy chủ.
// Đổi bất kỳ giá trị nào ở đây cần chủ dự án duyệt (xem AGENTS.md mục B.3).

/// Tên sản phẩm hiển thị cho người dùng.
const forkProductName = 'Lotus Share';

/// Chủ sở hữu sản phẩm, dùng ở dòng bản quyền.
const forkOwner = 'TsuMIND';

// Tên miền: nguồn DUY NHẤT là `ten-mien.json` ở gốc repo (phiếu 20261201-TMD1); test
// `test/unit/config/ten_mien_test.dart` chặn lệch. Mọi URL website trong ứng dụng ghép từ các hằng dưới đây.

/// Host trang sản phẩm (tên miền con 1 cấp của tsumind.com, cùng kiểu swico.tsumind.com).
const forkHomepageHost = 'lotus.tsumind.com';

/// Trang sản phẩm.
const forkHomepageUrl = 'https://$forkHomepageHost';

/// Host cũ của trang sản phẩm - vẫn phục vụ tới TM11, sau đó chỉ còn đường miễn trừ 301 (`/phien-ban.json`, `/tai-ve/`...).
/// Chỉ dùng làm dự phòng đọc tệp phiên bản; không hiển thị cho người dùng.
const forkLegacyHomepageUrl = 'https://lotus.tsudev.com'; // TMNC-EXCEPTION: dự phòng tới TM11

/// Host trang chủ hệ sinh thái.
const forkEcosystemHost = 'tsumind.com';

/// Trang chủ hệ sinh thái.
const forkEcosystemUrl = 'https://$forkEcosystemHost';

/// Chính sách quyền riêng tư dùng chung của cả hệ sinh thái (ECOSYSTEM_IDENTITY mục 4).
const forkPrivacyUrl = '$forkEcosystemUrl/privacy';

// Không có hằng URL GitHub: app không hiện/mở liên kết tới repo, Releases hay Org GitHub của hệ (PRODUCT_POLICY 3.10,
// ADR-0036, HD-0220). Tải thủ công/ghi chú phát hành mở trang trên website sản phẩm (`updateDownloadUrl`).

/// Ngôn ngữ mặc định CŨ (trước 26.11): chỉ dùng để giữ nguyên tiếng Việt cho máy đã cài mà chưa từng chọn ngôn ngữ.
/// Người dùng mới nhận ngôn ngữ hệ thống (PRODUCT_POLICY mục 1, yêu cầu chủ dự án 19/11/2026).
const legacyDefaultLocaleTag = 'vi';

/// Máy chủ tín hiệu WebRTC mặc định: KHÔNG có. WebRTC qua internet đưa dữ liệu ra ngoài mạng nội bộ - ngoài E1-E5 của ADR-0008
/// (bộ quy ước) nên tính năng TẮT lúc biên dịch (`webRTCEnabled = false`) và không ghim máy chủ nào. Muốn bật: ADR repo theo khuôn
/// E5 + chủ dự án duyệt, khai `exceptions` trong `network-egress.json`, rồi mới thêm địa chỉ ở đây.
const forkDefaultSignalingServers = <String>[];

/// Máy chủ STUN mặc định: KHÔNG có (cùng lý do với máy chủ tín hiệu).
const forkDefaultStunServers = <String>[];

/// Trang Ủng hộ chung của hệ sinh thái - kênh duy nhất (PRODUCT_POLICY 3.7, HD-0101). App chỉ MỞ trang này qua modal xác nhận,
/// không hiển thị số tài khoản/QR, không kèm tham số nào ngoài `app`.
const forkSupportPageUrl = '$forkEcosystemUrl/ung-ho?app=lotus';

/// Kênh cửa hàng của bản dựng (`--dart-define=TSU_KENH=play|appstore`); để trống ở mọi bản tải trực tiếp, winget, Scoop.
const _storeChannel = String.fromEnvironment('TSU_KENH');

/// Bản Google Play/App Store không có nút Ủng hộ (ADR-0030 mục 3.3). Hằng lúc biên dịch nên mã nút bị bỏ hẳn khỏi bản đó.
const forkSupportEnabled = _storeChannel != 'play' && _storeChannel != 'appstore';
