# ADR-0003 - Dừng dựng macOS/iOS trong CI, Windows ARM64 chỉ chạy tay

- **Trạng thái**: ĐÃ CHẤP NHẬN - 08/12/2026. Phần iOS đã thay bằng [ADR-0009](0009-ios-song-song-tep-ipa.md) ngày 27/12/2026
- **Gốc**: bộ quy ước ADR-0009 (thứ tự nền tảng, mục 2.2.1 + 2.4), phiếu `20261202-UT1`, `20261203-KN5R-lotus-share`; cổng
  `check-standards.sh` mục 5g + 5j (bộ quy ước `v13.62.0`)

## 1. Bối cảnh

Từ 02/12/2026 thứ tự nền tảng của hệ là Website → Windows → Android; macOS, iOS dừng (không dựng/ký/phát hành, không job CI
`macos-*`). Lotus Share là ngoại lệ duy nhất được làm Linux song song (giữ job Linux x64 + ARM64). Kiến trúc phụ (Windows ARM64) chỉ
được dựng khi chạy tay; Lotus Share không có lý do ngoại lệ (a) driver, (b) thành phần nạp vào tiến trình ARM64 gốc, (c) tải nặng có
số đo - Windows 11 trên ARM chạy bản x64 bằng giả lập.

## 2. Quyết định

1. Xoá `.github/workflows/apple.yml` (Simulator iOS, mở app macOS, `.ipa` không ký).
2. Gỡ job `macos` (DMG ký ad-hoc/công chứng) và `ios` (TestFlight) khỏi `.github/workflows/release-lotus.yml`, gỡ biến
   `APPLE_TEAM_ID_GHIM`.
3. Job `windows-arm64` và `cli-windows-arm64` chỉ chạy khi `workflow_dispatch` với ô `arm64 = true`. Bản thẻ đẩy lên chỉ có Windows x64;
   trang Tải về tự ẩn mục ARM64 khi bản phát hành không có tệp (`website/src/lib/noi-dung.ts`, hàm `goiNhanh`).
4. Giữ nguyên: script `scripts/apple/*`, tài liệu `docs/vi/APPLE-IOS-MACOS.md`, `docs/store/app-store.md`, mã `app/macos`,
   `app/ios`; bản macOS đã phát hành vẫn tải được. Khoá ký, updater không đổi.

## 3. Khôi phục khi chủ dự án ấn định lịch (ghi dòng `Lịch nền tảng (ADR-0009): macOS từ DD/MM/YYYY` vào `docs/ARCHITECTURE.md`)

```bash
git show 2d0b1012f67cb75b5ef20ae70486bccb3f230d25:.github/workflows/apple.yml > .github/workflows/apple.yml
git show 2d0b1012f67cb75b5ef20ae70486bccb3f230d25:.github/workflows/release-lotus.yml > /tmp/release-cu.yml   # chép lại khối job macos + ios + APPLE_TEAM_ID_GHIM
```

Dựng thử Windows ARM64: `gh workflow run release-lotus.yml -f arm64=true` (chạy tay trên main chỉ là build thử, KHÔNG tạo Release; muốn
có trong Release phải tải tệp của lượt đó lên Release có sẵn bằng `gh release upload`), hoặc lập ADR ngoại lệ kèm số đo.

## 4. Hệ quả

- Mỗi lần gộp/phát hành không còn tốn phút máy macOS (gấp 10 lần Linux) và runner ARM.
- Người dùng Windows ARM64 đang có: `website/public/phien-ban.json` không chứa URL theo nền tảng - hộp thoại cập nhật mở trang Tải về,
  nơi bản x64 luôn hiện (ADR-0009 mục 2.2.1 điểm 2 thoả). Release cũ và asset `arm64` giữ nguyên. Scoop `lotus-share` chỉ có x64;
  manifest winget kế tiếp chỉ khai bộ cài x64. Khi thêm `app-integrity.json` (APP_INTEGRITY, cổng 5e) mục `windows-arm64` trỏ gói x64,
  mục macOS đặt `paused: true`.
