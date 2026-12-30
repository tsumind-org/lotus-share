# ADR-0008: Khoá ký Android mới cho tên gói `com.tsumind.lotusshare`

- **Trạng thái**: Chấp nhận (chủ dự án duyệt 26/12/2026)
- **Thay**: phần "cùng keystore, `ANDROID_CERT_SHA256` không đổi" của mục Android B, Phase TM7b (`docs/PLAN.md`)

## 1. Bối cảnh

Tệp khoá ký APK không còn trên máy `dell` sau lần dựng lại 22/12/2026 (phiếu XD-0111) và chủ dự án không nhớ bản sao ngoại tuyến ở đâu.
Bản duy nhất chắc chắn còn là secret của Environment `ky-android`: workflow ký được, nhưng không tải về hay chuyển sang `release` được.

Android chỉ cập nhật đè khi cùng tên gói và cùng khoá. Kế hoạch đã định đổi tên gói sang `com.tsumind.lotusshare`; tên gói mới là ứng
dụng mới nên dùng được khoá riêng ngay từ bản đầu.

## 2. Quyết định

1. Khoá mới do chủ dự án tạo trên máy `dell` 26/12/2026 (script dùng một lần, còn trong lịch sử git ở `7ce9814b`). Bản sao mã hoá
   (`age`, mật khẩu do chủ dự án giữ) cất ở OneDrive của chủ dự án, thư mục `Lotus Share`; bản tải về lại khớp mã băm 26/12.
   Chủ dự án chọn làm tiếp với MỘT bản sao ngoài máy; nên thêm bản thứ hai (OneDrive đang báo đầy). Nạp khoá vào Environment
   `release` bằng `tools/day-khoa-ky-android.sh`: đã nạp 30/12/2026, vân tay khớp. Vân tay chứng thư:
   `cbc4239d29c0f27b31576e58ea978b60ae63784cd18fb89123542af7b4c0f01c`.
2. **Bản cầu nối** `com.tsudev.lotusshare`: bản cuối ký bằng khoá cũ qua Environment `ky-android`, dựng từ `main` TRƯỚC khi gộp PR #254. App ghim
   chứng thư theo tên gói: tên cũ chỉ nhận khoá cũ, tên mới chỉ nhận khoá mới.
3. PR #254 đổi `applicationId`, `ANDROID_CERT_SHA256`, tên gói và alias ở `tools/ky_apk.py` trong CÙNG một lần gộp. MUST NOT để `main` có tên gói cũ đi
   với khoá mới: mọi máy đang cài sẽ từ chối bản đó. Sau đó phát hành `com.tsumind.lotusshare`; mỗi bản duyệt một lần.
4. Chủ dự án xoá Environment `ky-android` khi ứng dụng mới chạy ổn. Trước đó MUST NOT xoá.

Windows, Linux, CLI, website và khoá updater không đổi. Không xoá bản phát hành cũ.

## 3. Hệ quả

- Máy chưa qua bản cầu nối không cập nhật được trong app sang tên gói mới: phải tải tay, xuất dữ liệu trước.
- Sau khi gộp #254, muốn vá `com.tsudev.lotusshare` phải gắn thẻ từ commit trước đó. Sau khi xoá `ky-android` thì không vá được nữa.
- Khôi phục khoá: `age -d -o goi.tar lotus-share-khoa-android-2026.age`, giải nén trong thư mục 0700, đặt `android-release-2026.p12` vào
  `~/.config/lotus-share/keys/` và `lotus-share-android-2026.env` vào `~/.config/tsumind/` (đều 0600), rồi xoá `goi.tar`. MUST NOT tạo khoá khác thay thế
  khi chưa thử khôi phục.
- Vân tay chứng thư công bố (trang Tải về, `docs/vi/PHAT-HANH.md`) đổi ở bản tên gói mới; ghi rõ cả hai vân tay và lý do.

## 4. Phương án đã loại

- Bỏ bản cầu nối: người dùng Android hiện tại không có đường cập nhật trong app.
- Làm lại toàn bộ sản phẩm: các nền tảng khác không dùng khoá này.
