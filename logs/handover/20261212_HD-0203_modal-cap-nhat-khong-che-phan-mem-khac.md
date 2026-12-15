# PHIẾU TRAO ĐỔI LIÊN DỰ ÁN - modal yêu cầu cập nhật không che phần mềm khác

- **Mã phiếu**: HD-0203
- **Từ**: tsumind-org/tsufiles (phiên TsuFiles) - **Đến**: lotus-share
- **Thời điểm**: 12/12/2026
- **Trạng thái**: ĐÓNG (15/12/2026)
- **Ưu tiên / hạn**: cao
- **AKB**: LES-20261212-0113-7ddd (tsufiles)

## 1. Bối cảnh

Chủ dự án báo (11/12/2026): modal khoá cập nhật toàn màn + luôn-trên-cùng + không đóng được làm người dùng không dùng được cả máy.
Bộ quy ước v13.88.0 (`APP_INTEGRITY.md` v2.8.0 mục 2.2, phiếu HD-0202) đã chuyển thành `MUST`: modal/thẻ yêu cầu cập nhật CHỈ khoá vùng
giao diện của sản phẩm, KHÔNG toàn màn, KHÔNG luôn-trên-cùng, không che phần mềm khác, KHÔNG ngăn thu nhỏ/ẩn/đóng.

## 2. Việc / đề xuất cụ thể

- [ ] Sync bộ quy ước 13.88.0, rà modal khoá + thẻ báo bản mới + toast của repo này theo mục 2.2: desktop cửa sổ cỡ vừa, không
  fullscreen/maximized, không always-on-top; di động màn/sheet trong app, không overlay hệ thống; thu nhỏ được; X/Back chỉ ẩn vào
  khay/nền, Thoát ở khay đóng hẳn; vẫn dừng dịch vụ nền + khoá chức năng bản cũ.
- [ ] Sửa test "bản cũ thấy yêu cầu cập nhật" (mục 6) cho khớp; sửa `docs` nhắc "toàn màn/không đóng được".

## 3. Bằng chứng

Mẫu sửa ở tsufiles: PR #287 (`ForcedUpdateService.ShowDialog`, `VersionGateModalTests`), #288, #289.

## 4. Bài học rút ra

Chữ "khoá" phải gắn phạm vi sản phẩm; luôn để lối ra cho người dùng.

## 5. Phương án và lý do

Không áp dụng (phiếu HD).

## 6. Tiêu chí xong

Modal/thẻ cập nhật không toàn màn, không luôn-trên-cùng, thu nhỏ/ẩn được; test đã sửa; phiếu điền Kết quả.

## 7. Kết quả (phiên nhận điền)

- **Đã làm**: Đồng bộ 13.95.2 xong (nhánh `chore/sync-quy-uoc-13.95`). Lotus Share chưa có modal khoá cập nhật mới (bản đã phát hành chỉ mở trang tải) - modal CN2 sẽ làm thẳng theo mục 2.2 v2.8.0: cửa sổ/màn trong app, không toàn màn, không luôn-trên-cùng, thu nhỏ/ẩn được, X/Back ẩn vào khay.
- **Ngày**: 15/12/2026
- **Ghi chú cho phiên gửi**: Ghi vào `docs/PLAN.md` Phase CN2 mục Modal.
- **Cập nhật 15/12/2026 (nhánh `feat/cn2-modal-cap-nhat`)**: modal CN2 là `AlertDialog` trong cửa sổ app (`app/lib/widget/dialogs/update_dialog.dart`):
  không toàn màn, không luôn-trên-cùng, cửa sổ vẫn thu nhỏ/đóng vào khay theo cài đặt sẵn có; Android Back khi bản đã ngừng hỗ trợ ⇒ đưa app về
  nền; vẫn dừng máy chủ nhận tệp. Test `app/test/unit/util/update_flow_test.dart` (nhóm `UpdateDialog`). Docs không còn câu "toàn màn".
