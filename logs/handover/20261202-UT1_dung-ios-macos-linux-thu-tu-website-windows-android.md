# PHIẾU - UT1: thứ tự nền tảng TUYỆT ĐỐI Website → Windows → Android; DỪNG ngay iOS/macOS

- **Mã phiếu**: 20261202-UT1 - **Từ**: phiên điều phối `tsudev-standards` - **Đến**: phiên của repo `lotus-share`
- **Trạng thái**: ĐÓNG (09/12/2026) - **Mức**: CAO (chủ dự án yêu cầu trực tiếp 02/12/2026, áp NGAY) - **Chuẩn**: bộ quy ước `v12.0.0`,
  `docs/adr/0009-thu-tu-nen-tang-website-windows-android.md`, `LANGUAGE_SELECTION.md` v4.0.0 mục 5.3, `PRODUCT_POLICY.md` v5.0.0 mục 2

## 1. Yêu cầu chủ dự án (nguyên ý)

Mọi dự án `MUST` có website giới thiệu riêng (chuyên nghiệp, hiện đại, gọn gàng/tối giản, không trùng giao diện/tính năng với dự án khác).
Chỉ Windows ⇒ website + phần mềm Windows hoàn thiện (tệp cài `.exe` + lệnh cài qua terminal). Windows + Android ⇒ website + Windows TRƯỚC,
rồi Android. Có cả iOS/macOS/Linux ⇒ website + Windows → Android; **iOS/macOS/Linux tạm dừng, hỏi chủ dự án để ấn định thời gian**, rồi
ghi vào kế hoạch để nhắc. **Mọi dự án đang có định hướng/kế hoạch macOS/iOS phải dừng NGAY** (tiết kiệm thời gian, tốc độ build).
Riêng **Lotus Share** làm song song Linux.

## 2. Đo trên máy (02/12/2026, chỉ đọc)

| Mục | Kết quả |
| --- | --- |
| Workflow dựng macOS/iOS | `apple.yml release-lotus.yml` |
| Workflow đóng gói Linux | `release-lotus.yml` |
| Workflow phát hành | `release-lotus.yml` |
| Thư mục nền tảng | ios macos linux android windows |

## 3. Việc phải làm

- [ ] **NGAY**: gỡ hoặc tắt mọi job macOS/iOS (`runs-on: macos-*`, `xcodebuild`, `flutter build ios|ipa|macos`, notarize) - đo được: `apple.yml release-lotus.yml`.
  Workflow là tệp nhạy cảm ⇒ PR riêng, chủ dự án duyệt. KHÔNG xoá Release/gói đã phát hành.
- [ ] **Linux: GIỮ và làm SONG SONG** (ngoại lệ duy nhất chủ dự án duyệt) - không tắt job đóng gói Linux.
- [ ] Bản kê phiên bản (nếu sản phẩm đã có bản ở nền tảng dừng): đặt `paused: true` cho nền tảng đó (`APP_INTEGRITY.md` 2.1.1) để người
  dùng hiện có không bị khoá. Lỗi bảo mật mức cao ở bản đã phát hành ⇒ báo chủ dự án, không tự dựng lại pipeline.
- [ ] Website: khối nền tảng ghi đúng "Có trên Windows" / "Android: sắp có" / "Linux, macOS, iOS: tạm dừng phát triển" (Linux: theo tiến độ song song);
  tệp `.exe` + lệnh `winget install --id <id> -e` / `scoop install tsumind/<app>` có nút sao chép; bố cục tối giản, không trùng sản phẩm khác.
- [ ] `docs/ARCHITECTURE.md` mục "Nền tảng": Website → Windows → Android + ngày đạt cổng Windows (ADR-0009 2.3); nền tảng dừng ghi
  "chờ chủ dự án ấn định". `docs/PLAN.md`: Phase Windows trước Android; bỏ/hoãn Phase iOS/macOS.
- [ ] KHÔNG tự chọn ngày cho iOS/macOS. Khi Windows + Android đạt cổng (hoặc có lý do người dùng thật) ⇒ hỏi chủ dự án
  (`AskUserQuestion`), có ngày ⇒ thêm Phase `⏰ <ngày>` vào PLAN + dòng `Lịch nền tảng (ADR-0009): <nền tảng> từ DD/MM/YYYY` vào
  ARCHITECTURE + nhắn phiên điều phối để ghi ADR-0009 mục 4.
- [ ] Đồng bộ bộ quy ước `v12.0.0` (`./scripts/sync-standards.sh --ref v12.0.0`); cổng `check-standards.sh` 5g đạt.
- [ ] Điền mục Kết quả, nhắn phiên điều phối (`ListAgents` → `SendMessage`).

## Kết quả (phiên repo điền)

- 09/12/2026: xong qua PR #141 (sync `v13.62.0`, ADR-0003 repo): xoá `apple.yml`, gỡ job `macos`/`ios` khỏi `release-lotus.yml`
  (lệnh khôi phục ở ADR-0003 mục 3); Linux x64 + ARM64 GIỮ (ngoại lệ Lotus Share); bản macOS/iOS đã phát hành giữ. `packaging/package.json`
  gỡ asset `macos-universal` (PR hậu #141). Bản kê `website/public/phien-ban.json` không có khối `platforms` nên chưa có chỗ đặt
  `paused: true` - ADR-0003 mục 4 ghi: khi thêm `app-integrity.json` thì macOS `paused: true`. Website + `docs/ARCHITECTURE.md` mục nền
  tảng: xong ở NN1 (PR #138). KHÔNG tự chọn ngày macOS/iOS - chờ chủ dự án ấn định. Cổng 5g đạt.
