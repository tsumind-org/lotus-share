# Phát hành và ký mã - Lotus Share

> Workflow: `.github/workflows/release-lotus.yml`. Cập nhật tài liệu này mỗi khi đổi khóa, nền tảng hay chuỗi tin cậy.

## 1. Định danh của sản phẩm

| Nền tảng | Định danh | Ghi chú |
| --- | --- | --- |
| Android | `applicationId` `com.tsumind.lotusshare` (tới 26.12.2701: `com.tsudev.lotusshare`, khoá ký khác) | `namespace` Kotlin giữ `org.localsend.localsend_app` (nội bộ, gộp upstream dễ) |
| iOS / macOS | bundle `com.tsudev.lotusshare`, nhóm ứng dụng `group.com.tsudev.lotusshare` | `DEVELOPMENT_TEAM` để trống tới khi có tài khoản Apple Developer |
| Windows | `lotus_share.exe`, bộ cài Inno `AppId` `{21D09887-EE8E-478B-B43F-BD492DE6EFE3}` | Không bao giờ dùng lại AppId của LocalSend: bộ cài sẽ ghi đè/gỡ LocalSend |
| Linux | ứng dụng GTK `com.tsudev.lotusshare`, tệp chạy `lotus_share`, gói `lotus-share` | AppImage tự cập nhật từ `gh-releases-zsync|tsumind-org|lotus-share` |
| CLI | `lotus-share-cli`, cấu hình `~/.config/lotus-share-cli` | Danh tính riêng, không dùng chung với LocalSend CLI |

Định danh đổi từ bản `tsudev-lotus` (`com.tsudev.lotus`, `tsudev_lotus.exe`, AppId `E6A866CD-...`) sang Lotus Share
ngày 12/11/2026 theo quyết định chủ dự án: bản cũ KHÔNG tự cập nhật; người dùng cài Lotus Share rồi gỡ bản cũ (hướng
dẫn ở trang Tải về, mục "Đã cài bản tsudev-lotus?").

Từ bản sau `1.18.2-lotus.4`, bộ cài Windows tự gỡ im lặng bản `tsudev-lotus` cũ (cùng máy, theo AppId cũ), tắt tiến
trình `tsudev_lotus.exe` và xóa khóa tự khởi động cũ, vì hai bản chạy song song tranh cổng 53420.

**Phiên bản + tên tệp** (từ `26.11.1801`, VERSIONING v3 / phiếu `logs/handover/20261117-V1_*`): phiên bản `YY.M.DDNN`,
số build `YYMDDNN` (Android `versionCode`, so sánh cập nhật), nhãn `vYY.M.DDNN`, tiêu đề Release `Lotus Share YY.M.DDNN`.
Tệp `lotus-share_<ver>_<os>-<arch>[-setup].<đuôi>`: `windows-<x64|arm64>-setup.exe` (bộ cài, kèm `chan-doan-mang.ps1`),
`windows-<x64|arm64>.zip`, `linux-<x64|arm64>.tar.gz`, `macos-universal.dmg`, `android-<universal|arm64|armv7|x64>.apk`,
CLI `lotus-share-cli_<ver>_<os>-<arch>`, `SHA256SUMS.txt`. **Ngoại lệ**: AppImage + `.zsync` GIỮ tên cũ
`lotus-share-<ver>-linux-<x86-64|arm-64>.AppImage` vì AppImage đã cài dò bản mới theo mẫu tên đó (thông tin cập nhật
zsync nhúng trong tệp, đổi là AppImageUpdate im lặng không thấy bản mới). Bản đến `2.0.0-lotus.7` theo khuôn cũ
`lotus-share-<ver>-<os>-<x86-64|arm-64>`, nhãn `v<x.y.z>-lotus.<n>` (bất biến, giữ nguyên). Đường dẫn ngắn luôn trỏ bản mới nhất: `lotus.tsumind.com/tai/<windows|android|macos|linux|
windows-arm|android-universal|linux-arm>` (sinh lúc build website vào `_redirects`, xem `docs/vi/KHAM-PHA-THIET-BI.md`
cho phần tường lửa của bộ cài).

Từ 2.0 Lotus Share có định danh, thư mục cấu hình (Windows `%APPDATA%\TsuMIND\Lotus Share`; bản trước dùng `%APPDATA%\Lotus Share`, được chép sang ở lần chạy đầu) và giao thức mạng riêng (cổng
53420, xem `docs/vi/KHAM-PHA-THIET-BI.md`), không dùng chung gì với ứng dụng khác.

## 2. Phát hành một bản mới

1. Phiên bản: `app/pubspec.yaml` (`x.y.z+<số build>`), `support/scripts/compile_windows_exe-inno.iss` (`MyAppVersion`),
   `cli/Cargo.toml`, `support/build/appimage/*.yml` phải trùng nhau (CI `packaging` kiểm). Phiên bản `YY.M.DDNN` theo
   NGÀY gắn nhãn, số build `YYMDDNN` (vd `26.11.1801+26111801`); nhãn `vYY.M.DDNN`. **Số build tăng sau mỗi bản phát
   hành** - kiểm tra cập nhật so sánh bằng số build.
2. Cập nhật `website/public/phien-ban-v2.json` và `phien-ban.json` (số nhân 10 cho bản cũ; xem `docs/vi/CAP-NHAT-BAT-BUOC.md`): `moiNhat` = số build mới; nâng
   `toiThieu` khi bản cũ không còn dùng được (đổi giao thức, lỗ hổng bảo mật). Deploy website SAU khi bản phát hành
   đã Publish, để người dùng bị yêu cầu cập nhật luôn tải được bản mới.
   **Từ 26.12.3101: GIỮ cả hai tệp ở 26.12.2701** cho tới khi 26.12.2502 gần như không còn (PLAN TM7b): bản đó đọc tệp này và không cài được
   gói Android tên mới, nâng lên là khoá người dùng mà không có đường cập nhật.
3. Mọi cổng kiểm xanh trên `main`, rồi gắn nhãn có chú thích và đẩy:

   ```bash
   git tag -a v26.11.1801 -m "Lotus Share 26.11.1801"
   git push origin v26.11.1801
   ```

4. Workflow build Windows x64, Linux (x64 + ARM64), Android, CLI (Windows x64, Linux x64 + ARM64); sinh SBOM, `SHA256SUMS.txt`, ký Sigstore, chứng thực SLSA, rồi
   tạo **bản nháp** phát hành. Chủ dự án kiểm (mục 4) rồi bấm Publish. Ngay sau đó chạy tay workflow Website deploy
   để trang Tải về cập nhật phiên bản và SHA-256 (`docs/vi/CAP-NHAT-BAT-BUOC.md` mục 3 bước 2).

Chạy tay từ nhánh (Actions > Phát hành > Run workflow) = build thử: ký Sigstore và chứng thực, không tạo bản phát hành, không cần duyệt. APK của build thử
CHƯA ký (artifact `android-chua-ky`).

Bản thẻ duyệt MỘT lần: job **Ký APK và mô tả gói cập nhật** (`ky-goi`, Environment `release`) chờ người duyệt bấm Approve trên trang run, sau khi mọi
gói đã dựng xong. Job dựng không thấy khoá nào; job ký không cài phụ thuộc của dự án (phiếu HD-0278).

- `tools/ky_apk.py` kiểm bốn APK chưa ký (tên gói, `versionCode`, căn lề), ký, rồi kiểm lược đồ v2 và chứng thư trùng `ANDROID_CERT_SHA256`.
  `publish` kiểm lại chữ ký cả bốn APK trước khi băm và phát hành.
- `tools/gop_goi.py` gom gói của các job: mỗi artifact chỉ được mang đúng tên tệp khai trong `GOI`, thừa hay thiếu đều dừng (một artifact không đè được gói của artifact khác; chưa chống job dựng giả tên artifact của ô ARM tuỳ chọn, xem THREAT_MODEL); gói có mô tả đã ký thì đối
  chiếu cỡ và SHA-256. Thêm nền tảng hay đổi tên gói thì sửa `GOI` cùng lúc (`tools/test_gop_goi.py` chặn lệch với workflow).
  `apksigner` ghim phiên bản + SHA-256; ảnh máy chạy bỏ bản đó thì nâng cả hai hằng số trong tệp.
- `tools/ky_mo_ta_goi.py` ghi `lotus-share_<ver>_update-<nền tảng>-<kiến trúc>.json` + `.sig` cho mọi gói ở `data/updater/dich.json`
  (thiếu gói bắt buộc ⇒ dừng; khoá công khai suy ra từ secret phải trùng `data/updater/jwks.json`). App/CLI chỉ cài qua cập nhật một chạm
  khi mô tả gói kiểm được bằng khoá ghim (ADR-0004). Thẻ beta/rc có APK ký nhưng không có mô tả gói.

Từ 08/12/2026 (ADR-0003 của repo, ADR-0009 bộ quy ước): không còn job macOS/iOS; Windows ARM64 (`windows-arm64`,
`cli-windows-arm64`) chỉ chạy khi chạy tay với ô `arm64` (`gh workflow run release-lotus.yml -f arm64=true` - build thử, không tạo Release),
bản thẻ chỉ có Windows x64. Job ARM64 (`linux-arm64` trên `ubuntu-22.04-arm`, CLI Linux ARM64, Windows ARM64 khi chạy tay) chạy
`continue-on-error`: lỗi ở đó không chặn bản x64, nhưng bản phát hành sẽ THIẾU gói đó - kiểm danh sách tệp trước khi
Publish. AppImage Linux ARM64 dựng bằng appimage-builder chạy thẳng trên máy ARM (ảnh Docker của action chỉ có
amd64), phụ thuộc Python ghim hash ở `support/build/appimage/requirements-arm64.txt`; gói `.deb`/`.rpm` arm64 do kho
`pkg.tsumind.com` dựng từ tar.gz.

## 3. Khóa và chứng thư

| Thứ | Ở đâu | Ai giữ |
| --- | --- | --- |
| Khóa ký APK cũ, `com.tsudev.lotusshare` | CHỈ còn ở secret của Environment `ky-android` (chỉ `main` + thẻ `v*`): ký được, không tải về hay nạp lại được. Tệp gốc không còn trên máy `dell`, chưa tìm ra bản sao (ADR-0008) | MUST NOT xoá Environment này trước khi ứng dụng tên mới chạy ổn |
| Khóa ký APK mới, `com.tsumind.lotusshare` (RSA 4096, PKCS12, hạn 30 năm) | `~/.config/lotus-share/keys/android-release-2026.p12`; mật khẩu ở NƠI KHÁC: `~/.config/tsumind/lotus-share-android-2026.env` (đều 0600, NGOÀI repo). Sao lưu mã hoá: OneDrive của chủ dự án, khôi phục theo ADR-0008 mục 3 | Chủ dự án: mất khóa = người dùng phải gỡ ứng dụng để cài bản sau |
| Bản khóa mới cho CI | Secret `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD` của Environment `release` | Đã nạp 30/12/2026 bằng `tools/day-khoa-ky-android.sh` (kiểm vân tay chứng thư trước khi nạp; mật khẩu qua stdin, không qua argv) |
| Dấu vân tay chứng thư APK | Ghim trong workflow (`ANDROID_CERT_SHA256`) | Secret bị tráo thì phát hành dừng |
| Ký `SHA256SUMS.txt` | Sigstore keyless (OIDC của GitHub Actions) | Không có khóa nào để lộ |
| Khoá updater Ed25519 `lotus-share-updater-2026` (ký mô tả gói) | Secret `LOTUS_UPDATER_KEY` của Environment `release` (chỉ thẻ `v*`, người duyệt bắt buộc); khoá công khai `data/updater/jwks.json`, ghim `packages/core/src/update/keys.rs` | Chủ dự án; không sao lưu - mất ⇒ xoay bằng bản ghim hai khoá (ADR-0004 mục 6) |
| Authenticode (Windows), Developer ID (macOS) | Chưa có | Việc mở trong `logs/STATE.md` |

SHA-256 chứng thư APK `com.tsumind.lotusshare` (các bản sau 26.12.2701, ghim ở `ANDROID_CERT_SHA256`):
`cbc4239d29c0f27b31576e58ea978b60ae63784cd18fb89123542af7b4c0f01c`

SHA-256 chứng thư APK `com.tsudev.lotusshare` (tới 26.12.2701):
`ad1be603b39b0c211c3ac4c4f890e1c85509209807a029380738089399be1f45`

## 4. Người dùng kiểm chứng tệp tải về

```bash
# 1) Tệp khớp danh sách băm
sha256sum -c --ignore-missing SHA256SUMS.txt

# 2) Danh sách băm do đúng workflow phát hành của repo này ký (Sigstore)
cosign verify-blob SHA256SUMS.txt --bundle SHA256SUMS.txt.sigstore.json \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity-regexp '^https://github.com/tsumind-org/lotus-share/\.github/workflows/release-lotus\.yml@refs/tags/v[0-9.]+(-lotus\.[0-9]+)?$'

# 3) Tệp được build trên GitHub Actions từ mã nguồn của repo này (chứng thực SLSA)
gh attestation verify lotus-share_<phiên bản>_windows-x64-setup.exe -R tsumind-org/lotus-share

# 4) APK ký bằng khóa TsuMIND (Android SDK build-tools)
apksigner verify --print-certs lotus-share_<phiên bản>_android-universal.apk   # SHA-256 phải khớp mục 3
```

Bản phát hành trước 30/11/2026 (khi org GitHub còn tên `tsudev-org`) mang danh tính ký cũ / Releases built before 30/11/2026 carry the old signing identity: dùng / use `tsudev-org/lotus-share` thay cho / instead of `tsumind-org/lotus-share` (TMNC-EXCEPTION).

## 5. Giới hạn hiện tại (nói thẳng với người dùng)

- **Windows**: chưa ký Authenticode, SmartScreen cảnh báo ở lần chạy đầu. Hướng xử lý không tốn phí: đăng ký SignPath
  Foundation (miễn phí cho mã nguồn mở) hoặc Azure Trusted Signing khi có ngân sách; workflow chỉ cần bỏ `/DSkipSignTool`.
- **macOS**: ký ad-hoc (dự án Xcode đặt `CODE_SIGN_IDENTITY = "-"`, ký thủ công, không cần đội ký Apple), chưa công
  chứng; Gatekeeper yêu cầu "Vẫn mở". Có Developer ID thì đổi lại ký tự động + `DEVELOPMENT_TEAM`.
- **iOS**: chưa phát hành được (App Store/TestFlight cần Apple Developer Program, kế hoạch tháng 12/2026).
- **MSIX / menu chia sẻ Windows 11**: không dùng (gói thưa cần chứng thư ký mã); menu chuột phải dùng "Gửi tới".
