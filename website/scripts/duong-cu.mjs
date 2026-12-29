// Đường dẫn đã công bố trước 29/12/2026 -> trang mới (ADR-0045 bộ quy ước, phiếu HD-0245). 301 giữ VĨNH VIỄN: ứng dụng đã phát
// hành mở /tai-ve/, bộ cài Windows ghi /tai-ve/ vào mục gỡ cài đặt, hồ sơ ký mã ghi /chinh-sach-ky-ma/. MUST NOT dùng lại đường
// dẫn cũ cho nội dung khác. Cột đầu không có "/" cuối: tao-chuyen-huong.mjs sinh cả hai dạng để không đi qua hai chặng.
/** @type {[string, string][]} */
export const DUONG_CU = [
  ['/tai-ve', '/download/'],
  ['/huong-dan', '/docs/'],
  ['/nhat-ky', '/changelog/'],
  ['/bao-mat', '/security/'],
  ['/bao-mat/kien-truc', '/security/architecture/'],
  ['/ban-quyen', '/license/'],
  ['/chinh-sach-ky-ma', '/code-signing-policy/'],
  ['/ung-ho', '/'],   // trang ủng hộ đã bỏ (ADR-0047 bộ quy ước)
];

/** Dòng `_redirects` của Cloudflare cho mọi đường dẫn cũ. */
export const DONG_301 = DUONG_CU.flatMap(([cu, moi]) => [`${cu} ${moi} 301`, `${cu}/ ${moi} 301`]);
