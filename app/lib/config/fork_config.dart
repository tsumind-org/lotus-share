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

/// Kho mã nguồn.
const forkRepositoryUrl = 'https://github.com/tsumind-org/lotus-share';

/// Trang phát hành, nơi người dùng tải bản cập nhật.
const forkReleasesUrl = 'https://github.com/tsumind-org/lotus-share/releases/latest';

/// Ngôn ngữ mặc định CŨ (trước 26.11): chỉ dùng để giữ nguyên tiếng Việt cho máy đã cài mà chưa từng chọn ngôn ngữ.
/// Người dùng mới nhận ngôn ngữ hệ thống (PRODUCT_POLICY mục 1, yêu cầu chủ dự án 19/11/2026).
const legacyDefaultLocaleTag = 'vi';

/// Máy chủ tín hiệu WebRTC mặc định - hạ tầng của TsuMIND.
/// Tính năng WebRTC hiện TẮT ở thời điểm biên dịch (`webRTCEnabled = false`), nên ứng dụng
/// không kết nối tới các địa chỉ này. Trước khi bật: dựng máy chủ từ thư mục `server/` tại
/// `signal.lotus.tsumind.com` (task trong logs/STATE.md).
const forkDefaultSignalingServers = ['wss://signal.$forkHomepageHost/v1/ws'];

/// Máy chủ STUN mặc định (Cloudflare, cùng nhà cung cấp hạ tầng với tsumind.com; chỉ dùng khi bật WebRTC).
const forkDefaultStunServers = ['stun:stun.cloudflare.com:3478'];

/// Trang Ủng hộ chính thức (kênh duy nhất, nguồn dữ liệu website/src/data/ung-ho.json). App chỉ MỞ trang này,
/// không tự hiển thị số tài khoản/QR (phiếu ~/projects/logs/handover/20261112-01 mục 3).
const forkSupportPageUrl = '$forkHomepageUrl/ung-ho/';

/// Kênh ủng hộ hiển thị ở trang "Ủng hộ" - nguồn DUY NHẤT. Chỉ chứa địa chỉ thuộc hệ TsuMIND
/// (`tsumind.com`, `*.tsumind.com`, `github.com/tsumind-org`); kiểm thử chặn địa chỉ ngoài hệ.
/// Danh sách trống thì trang Ủng hộ bị ẩn khỏi Cài đặt.
const forkSupportLinks = <({String label, String url})>[
  (label: '$forkHomepageHost/ung-ho', url: forkSupportPageUrl),
  (label: forkEcosystemHost, url: forkEcosystemUrl),
  (label: forkHomepageHost, url: forkHomepageUrl),
  (label: 'GitHub', url: forkRepositoryUrl),
];
