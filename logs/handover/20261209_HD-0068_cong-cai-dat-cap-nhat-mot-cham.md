# PHIẾU TRAO ĐỔI LIÊN DỰ ÁN - Cổng chặn phát hành: cài theo người dùng vào `TsuMIND` + cập nhật một chạm (bộ quy ước 13.70.0)

- **Mã phiếu**: HD-0068
- **Từ**: `tsumind-org/tsumind-standards` (phiên điều phối, KN-0049) - **Đến**: `tsumind-org/lotus-share`
- **Thời điểm**: 22:30 09/12/2026
- **Trạng thái**: ĐÓNG (10/12/2026, chờ gộp PR nhánh `feat/cn2-inno-theo-nguoi-dung`)
- **Ưu tiên / hạn**: chặn phát hành - trước bản phát hành kế tiếp; `check-standards.sh` 5e TRƯỢT từ 23/12/2026
- **AKB**: LES-20261209-1912-9adf (lotus-share)

## 1. Bối cảnh

Chỉ đạo chủ dự án 09/12/2026: mọi phần mềm/app/công cụ của hệ TsuMIND có bản mới ⇒ bản đã cài hiện yêu cầu cập nhật, bấm là thiết bị tự tải
và tự cài đúng bản cho hệ điều hành/kiến trúc; cài/lưu/cập nhật ở chỗ thống nhất `TsuMIND`. Bộ quy ước `13.70.0` (KN-0049) đưa vào
`APP_INTEGRITY.md` v2.6.0 mục 0.1, 2.7, 8.1 và `INSTALL_LOCATIONS.md` v1.2.0 mục 1 luật 5, mục 3, mục 7; thêm cổng **chặn phát hành**
`.standards/scripts/check-install-update.sh`.

## 2. Việc / đề xuất cụ thể

- [ ] Đồng bộ bộ quy ước lên `13.70.0` (`./scripts/sync-standards.sh`).
- [ ] Sửa cho tới khi `.standards/scripts/check-install-update.sh` thoát 0. Kết quả quét bản sao trên máy 09/12/2026:
  - thiếu app-integrity.json mà có workflow phát hành .github/workflows/release-lotus.yml (APP_INTEGRITY.md mục 8.1)
  - support/scripts/compile_windows_exe-inno.iss: PrivilegesRequired phải là lowest (đang: không khai = admin) - cài theo người dùng, không UAC
  - support/scripts/compile_windows_exe-inno.iss: bỏ PrivilegesRequiredOverridesAllowed=dialog - cho người dùng chọn cài theo máy (cần UAC)
  - support/scripts/compile_windows_exe-inno.iss: DefaultDirName={autopf}\Lotus Share - phải là {userpf}\TsuMIND\<Sp> (INSTALL_LOCATIONS.md mục 2)
  - support/scripts/compile_windows_exe-inno.iss: lối tắt {autoprograms}\Lotus Share - phải nằm trong nhóm Start Menu {autoprograms}\TsuMIND\ (INSTALL_LOCATIONS.md mục 2)
  - support/scripts/compile_windows_exe-inno.iss: lối tắt {autoprograms}\{cm:NetDoctorName} - phải nằm trong nhóm Start Menu {autoprograms}\TsuMIND\ (INSTALL_LOCATIONS.md mục 2)
- [ ] Workflow phát hành chạy `.standards/scripts/check-install-update.sh` TRƯỚC bước tạo Release/đẩy cửa hàng (`APP_INTEGRITY.md` 8.1).
- [ ] `app-integrity.json` khai `update_gate.silent_test` trỏ test 6 ca cập nhật một chạm (`APP_INTEGRITY.md` 2.7), hoặc
      `silent_update: {"na": "<lý do>"}` khi mọi kênh chỉ cho mở cửa hàng/in lệnh.
- [ ] Rà phần cổng không đọc được (Velopack, MSIX, Flutter tự đóng gói, .NET): cài theo người dùng, dữ liệu `%APPDATA%\TsuMIND\<Sp>`,
      luồng cập nhật không mở trình duyệt/không trình cài có giao diện/chọn gói đúng kiến trúc; đổi chỗ đã phát hành ⇒ bước chép
      `INSTALL_LOCATIONS.md` mục 6 + test nâng cấp.

## 3. Bằng chứng

- Lệnh tái hiện: `~/projects/tsudev-standards/tsudev-standards/scripts/check-install-update.sh --root <repo>` (bản 13.70.0).
- Phiếu gốc: `tsumind-standards` `logs/handover/20261209_KN-0049_cap-nhat-mot-cham-va-thu-muc-tsumind-toan-he.md` (bảng toàn hệ mục 7).

## 4. Bài học rút ra

- Chuẩn `MUST` mà cổng chỉ "LƯU Ý" ⇒ repo trôi khỏi chuẩn nhiều tuần không ai biết; luật chạm mọi người dùng cần cổng ở workflow phát hành.
- Inno `{autopf}` chỉ là theo người dùng khi `PrivilegesRequired=lowest` VÀ không có `PrivilegesRequiredOverridesAllowed`; Tauri bỏ trống
  `bundle.targets` = `all` = có cả MSI cài theo máy.

## 6. Tiêu chí xong

- `check-install-update.sh` thoát 0 trên `main`; workflow phát hành gọi cổng; `check-standards.sh` 5e không còn LƯU Ý về cổng cài đặt.

## 7. Kết quả (phiên nhận điền)

- **Đã làm**: sync 13.74.0; Inno `PrivilegesRequired=lowest`, `{userpf}\TsuMIND\Lotus Share`, lối tắt `{autoprograms}\TsuMIND\`, bước chuyển bản
  cài theo máy/theo người dùng cũ (kiểm cài thật trên runner, job CI `inno`); `app-integrity.json` (`silent_update` = `na` tới khi modal CN2 xong);
  `release-lotus.yml` job `prepare` gọi cổng qua `scripts/cong-cai-dat.sh`. Cổng thoát 0.
- **Ngày**: 10/12/2026
- **Ghi chú cho phiên gửi**: gói đồng bộ thiếu `check-install-update.sh` (không có trong `sync-scripts.list`) ⇒ phiếu LO-0033; 5e vẫn LƯU Ý
  "thiếu" tới khi sửa. Đổi thư mục cài chạm hợp đồng TsuFiles ⇒ phiếu HD-0135 ở tsufiles.
