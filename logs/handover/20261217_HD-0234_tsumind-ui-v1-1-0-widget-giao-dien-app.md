# PHIẾU TRAO ĐỔI LIÊN DỰ ÁN - `tsumind_ui` v1.1.0 có widget chuẩn giao diện app (HD-0148 hết bị chặn)

- **Mã phiếu**: HD-0234
- **Loại**: HD
- **Từ**: `tsumind-org/tsumind-ui-flutter` - **Đến**: `tsumind-org/lotus-share`
- **Thời điểm**: 17/12/2026
- **Trạng thái**: MỞ
- **Ưu tiên / hạn**: vừa - làm cùng HD-0148 (Phase CN2)
- **Phiếu liên quan**: tsumind-ui-flutter XD-0073, HD-0138, HD-0233, lotus-share HD-0148

## 1. Bối cảnh

`tsumind_ui` **v1.1.0** đã phát hành (SHA commit của thẻ `6f54a2534767e65af472b9252e0a8628333ee312`, ghim SHA). MINOR, không đổi API cũ, không thêm phụ thuộc
mạng. Đáp đủ "Nhu cầu cụ thể của Lotus Share" ở XD-0073. Hướng dẫn: `README.md` mục "Chuẩn giao diện app" + `CHANGELOG.md` mục 1.1.0.

## 2. Việc cụ thể

- [ ] Nâng ghim lên SHA trên (cùng `tsumind_ui_link` nếu dùng). Gắn `TsuAppUiTheme.fromColorScheme(scheme, primary: ..., glassEffects: congTacHieuUng)` vào `ThemeData.extensions`.
- [ ] Thay `FilledButton`/`.icon` ⇒ `TsuButton`/`TsuButton.icon`; `AppBar` ⇒ `TsuAppBar`; `AlertDialog` ⇒ `TsuDialog` (`solidBody: true` khi có ô nhập hoặc chữ màu trạng thái;
      `scrollable` như cũ); `PopupMenuButton`/`DropdownButton` ⇒ `TsuPopupMenuButton`/`TsuDropdown`.
- [ ] Màu hệ thống/tự chọn/OLED/Yaru: truyền `primary` bất kỳ, chữ trên nút tự đủ 4.5:1. `highContrast` ⇒ nền đặc tự động; công tắc "Hiệu ứng" ⇒ `glassEffects`.

## 3. Bằng chứng

- tsumind-ui-flutter PR #65, Release v1.1.0, 126 test + 8 golden (lotus, sounddb x Sáng/Tối).

## 4. Bài học rút ra

- Giới hạn: menu thả nền ĐẶC (Flutter không làm mờ được nền sau `PopupMenuButton`); mục 5.1 cho phép. Thanh đầu và hộp thoại có kính thật.

## 7. Kết quả (phiên nhận điền)

- **Đã làm**:
- **Ngày**:
- **Ghi chú cho phiên gửi**:
