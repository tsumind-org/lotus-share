# PHIẾU - NB1R: dữ liệu tuyệt đối ở thiết bị - kiểm kê đường mạng, gỡ tài khoản/báo lỗi mạng, khai `network-egress.json`

- **Mã phiếu**: 20261202-NB1R - **Từ**: phiên điều phối `tsudev-standards` - **Đến**: phiên của repo `lotus-share`
- **Trạng thái**: MỞ - **Mức**: CAO - **Chuẩn**: bộ quy ước `v12.0.0`, `docs/adr/0008-du-lieu-tuyet-doi-o-thiet-bi.md`,
  `PRODUCT_POLICY.md` v5.0.0 mục 7, `APP_INTEGRITY.md` v2.0.0, `SECURITY_BASELINE.md` 12.8
- **Hạn**: trước bản phát hành kế tiếp của repo (cổng `check-standards.sh` 5f đang LƯU Ý, sẽ TRƯỢT khi có `network-egress.json`)

## 1. Quyết định chủ dự án (02/12/2026, D-NB1)

"Tuyệt đối - chỉ kiểm phiên bản": KHÔNG có đường đưa dữ liệu/tài nguyên người dùng lên internet. Mạng chỉ dùng: E1 GET bản kê phiên bản
có chữ ký, E2 tải gói đã ký, E3 cơ chế cửa hàng, E4 mạng nội bộ (`LOCAL_SYNC.md`), E5 ngoại lệ chức năng chính có ADR repo + chủ dự án
duyệt. Bỏ tài khoản/đăng nhập, telemetry, báo lỗi qua mạng (thay bằng "Xuất báo lỗi ra tệp"), chứng thực gửi máy chủ, SDK bên thứ ba có
mạng, phông/CDN tải lúc chạy, cấu hình từ xa. Pro: cửa hàng hoặc mã kích hoạt ngoại tuyến `.tsulic`.

## 2. Đo trên máy (02/12/2026, cổng egress với tệp khai tạm chỉ có `tsumind.com`/`github.com`)

32 vị trí - `developer.apple.com` ×4, `lotus.tsudev.com` ×2, `10.0.0.1` ×2, `192.168.0.1` ×2, `[2a02::1]` ×2, `192.168.1.1` ×2, `api.osv.dev` ×2, `pkg.tsudev.com` ×2

Số đo là điểm khởi đầu: có thể gồm liên kết tài liệu, không gian tên định dạng tệp (khai `neutral_hosts`), công cụ dựng (khai
`scan_exclude` + lý do). Mỗi vị trí còn lại là một đường mạng phải gỡ hoặc khai đúng E1-E5.

## 3. Việc phải làm

- [ ] Kiểm kê (ghi bảng vào mục Kết quả): mọi đường mạng (URL, client HTTP/WebSocket, SDK), tài khoản/đăng nhập, báo lỗi/telemetry,
  chứng thực app, phông/CDN, vị trí dữ liệu, `allowBackup`, quyền mạng Android.
- [ ] Lập Phase gỡ trong `docs/PLAN.md` (bản phát hành kế tiếp); sản phẩm đã có tài khoản trên máy chủ ⇒ thông báo trước + cho xuất + xoá
  theo Luật 91/2025/QH15, ghi nhật ký xoá (ADR-0008 mục 3); người đã mua Pro theo tài khoản ⇒ báo chủ dự án cấp `.tsulic`.
- [ ] Chép `.standards/templates/network-egress.json` ra gốc repo, khai đúng; `.standards/scripts/check-network-egress.sh` đạt.
- [ ] Test chế độ máy bay (đủ tính năng trừ kiểm cập nhật) + đo proxy trước phát hành: 0 yêu cầu ngoài E1-E5.
- [ ] Cần internet cho chức năng chính ⇒ ADR repo theo khuôn E5 (ADR-0008 mục 2.3) + chủ dự án duyệt, khai `exceptions`.
- [ ] `/privacy`: "không thu thập, không gửi dữ liệu người dùng; mạng chỉ để kiểm phiên bản/tải cập nhật".
- [ ] Điền mục Kết quả, nhắn phiên điều phối.

## Kết quả (phiên repo điền)

- 16/12/2026 (nhánh `feat/cn2-network-egress`): `network-egress.json` ở gốc repo, `check-network-egress.sh` ĐẠT (19 -> 0 vi phạm).
  Kiểm kê: E1 `lotus.tsumind.com/phien-ban.json` (+ `lotus.tsudev.com` dự phòng tới TM11); E2 `github.com` + `release-assets.githubusercontent.com`
  (ghim `ALLOWED_HOSTS` lõi Rust); E4 multicast + HTTPS nội bộ; không tài khoản/telemetry/báo lỗi mạng/SDK mạng bên thứ ba/phông CDN.
  Đã gỡ: máy chủ tín hiệu + STUN WebRTC mặc định (tính năng tắt lúc biên dịch; bật lại cần ADR E5). Android `allowBackup="false"`,
  bỏ `usesCleartextTraffic`. Liên kết chú thích Swift macOS bỏ scheme. `scan_exclude`: công cụ dựng (`tools/`, `website/scripts/`, cargokit).
  Bảng ở `docs/ARCHITECTURE.md`; `/privacy/` đã có bảng kết nối, thêm dòng tải cập nhật.
- Còn: test chế độ máy bay + đo proxy trước phát hành (PLAN CN2 mục Test 2.7). Không có tài khoản trên máy chủ nên không cần xoá/xuất.
