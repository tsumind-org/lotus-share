# ADR-0007: Gỡ mọi lối ủng hộ

- Trạng thái: chấp nhận, 24/12/2026. Thay phần Ủng hộ của ADR-0006 (điểm 3).
- Căn cứ: ADR-0047 của bộ quy ước (chủ dự án quyết 23/12/2026): hệ không nhận tiền ủng hộ.

## Quyết định

- App: bỏ nút Ủng hộ ở Cài đặt và Giới thiệu, hộp thoại, `forkSupportPageUrl`, chuỗi ở mọi ngôn ngữ, và cờ dựng `TSU_KENH`
  (cờ chỉ dùng để ẩn nút này ở bản cửa hàng).
- Website: bỏ trang `/ung-ho/`, dữ liệu tài khoản ngân hàng, mã QR và công cụ sinh mã.
- GitHub: xoá `FUNDING.yml`; `CODEOWNERS` giữ dòng của tệp này để thêm lại phải được duyệt.

## Hệ quả

- Hộp thoại hỏi trước khi mở liên kết ngoài app (ADR-0006) giữ nguyên.
- `/ung-ho/` trả trang 404. (Từ 29/12/2026: 301 về trang chủ, theo ADR-0047 của bộ quy ước.)
