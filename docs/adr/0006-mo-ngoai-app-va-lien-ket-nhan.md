# ADR-0006: Mở ra ngoài app qua modal + danh sách trắng; liên kết do thiết bị khác gửi

- **Trạng thái**: CHẤP NHẬN (16/12/2026, agent theo uỷ quyền chủ dự án - ADR-0018 bộ quy ước).
- **Phiếu**: `logs/handover/20261210_HD-0101_go-pro-va-modal-ngoai-app.md`; Phase CN2 (`docs/PLAN.md`).
- **Chuẩn**: `PRODUCT_POLICY.md` v7.4.0 mục 3.7, 3.9 (kể cả điểm 5), 3.10; mẫu `templates/UNG_HO_VA_MO_NGOAI_APP.md`.

## 1. Bối cảnh

App mở trình duyệt thẳng từ nhiều chỗ (Giới thiệu, Cài đặt, trang Ủng hộ, Tải thủ công) và mở NGAY liên kết trong tin nhắn văn bản do
thiết bị khác gửi tới, với mọi scheme (`file:`, `intent:`, `ms-msdt:`...) - người gửi trong cùng Wi-Fi chỉ cần người nhận bấm Mở. Trang
Ủng hộ cũ liệt kê ba địa chỉ; chuẩn giờ chỉ cho một modal "Ủng hộ tính năng mới" dẫn tới `tsumind.com/ung-ho?app=<id>`.

## 2. Quyết định

1. Một lối duy nhất gọi `url_launcher`: `app/lib/widget/dialogs/open_external_dialog.dart` (test chặn chỗ gọi thứ hai). Lối ra do app quyết
   định đi qua `allowedAppLink` (`app/lib/util/link_policy.dart`): `https`, cổng 443, `tsumind.com`/`*.tsumind.com` so theo nhãn, kiểm cú
   pháp trên chuỗi gốc như mẫu mục 3 điểm 5; mở chuỗi tuần tự hoá lại. App chưa có trang cửa hàng nên chưa có đích cửa hàng.
2. Mọi lối ra hiện modal xác nhận (focus Huỷ; Esc, quay lại, chạm ngoài = Huỷ; không "Đừng hỏi lại"). Ngoại lệ đúng mục 3.9 điểm 3: nút
   "Tải bản mới" của modal khoá cập nhật không hỏi thêm, vẫn qua danh sách trắng. "Tải thủ công" ở các bước khác có hỏi.
3. (Bị ADR-0007 thay ngày 24/12/2026: gỡ mọi lối Ủng hộ.) Trang "Ủng hộ" cũ bỏ; nút Ủng hộ chỉ ở Cài đặt + Giới thiệu, mở modal nguyên văn của mẫu. Bản dựng `--dart-define=TSU_KENH=play|appstore`
   bỏ nút lúc biên dịch (`forkSupportEnabled` là hằng, nhánh chết bị loại khỏi mã máy); iOS vẫn ẩn như trước. Chuỗi
   của modal vẫn nằm trong tệp chuỗi slang chung (không ai hiện được nó trong bản cửa hàng) - tách chuỗi theo kênh khi thật sự nộp cửa hàng. Mã sản phẩm `lotus` theo `tokens/products/lotus.json`.
4. "Điều khoản sử dụng" (chỉ macOS/iOS) trỏ `lotus.tsumind.com/terms/` thay trang của Apple (ngoài danh sách trắng).
5. **Liên kết trong tin nhắn do thiết bị khác gửi** (ngoại lệ 3.9 điểm 5): nhận văn bản là chức năng chính và người gửi tự chọn địa chỉ, nên
   không ghim tên miền. Điều kiện: (a) chỉ mở khi người nhận bấm Mở trên chính tin nhắn đó; (b) qua đủ kiểm cú pháp của mẫu (chỉ `https`,
   không `userinfo`, không `\`, không `%` ở máy chủ, không dấu chấm cuối, không `xn--`, chỉ ASCII), cổng tuỳ ý; mở chuỗi tuần tự hoá lại.
   Khác điểm 5: VẪN hiện modal, với câu "Liên kết này do thiết bị khác gửi tới" - nguồn là máy lạ trong mạng, không phải người dùng tự nhập.
   Không qua kiểm ⇒ chỉ còn nút Chép.

## 3. Hệ quả

- Liên kết `http://` trong mạng nội bộ (vd. trang quản trị bộ định tuyến) không còn nút Mở; người nhận chép rồi tự mở.
- Lỗ "bấm Mở là chạy scheme tuỳ ý" đóng; `THREAT_MODEL.md` mục 2.4 cập nhật.
- Có `tsumind_ui` bản có `showTsuOpenExternal`/`TsuSupportDialog` (phiếu XD-0073/XD-0074) ⇒ chuyển sang dùng, giữ test.
