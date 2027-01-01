# ARCHITECTURE.md - Lotus Share

Tệp khai báo kiến trúc theo bộ quy ước (`LANGUAGE_SELECTION.md` 5.2-5.3, `PRODUCT_POLICY.md` 5.1). Chi tiết kỹ thuật
(isolate, lõi Rust, cầu nối Flutter, FOSS build) ở [`KIEN-TRUC-KY-THUAT.md`](KIEN-TRUC-KY-THUAT.md); bảo mật ở
[`vi/KIEN-TRUC-BAO-MAT.md`](vi/KIEN-TRUC-BAO-MAT.md); giao thức ở [`GIAO-THUC-LOTUS-V2.md`](GIAO-THUC-LOTUS-V2.md).

## Tổng quan

| Lớp | Ngôn ngữ / công nghệ | Ghi chú |
| --- | --- | --- |
| Lõi (giao thức, HTTPS, mã hoá, khám phá thiết bị) | Rust (`packages/core`) | Dùng lại cho mọi nền tảng + CLI |
| Giao diện | Flutter / Dart (`app/`) | Kotlin/Swift/C++ chỉ ở lớp nền tảng sinh sẵn |
| Công cụ dòng lệnh | Rust (`cli/`, `lotus-share-cli`) | |
| Website sản phẩm | Astro tĩnh (`website/`) trên Cloudflare Workers | JavaScript phía trình duyệt chỉ có `theme.js` |

Stack khớp bảng mục 5.2 ("Sản phẩm đa nền tảng": lõi Rust + Flutter). Khoảng trống so với 6 quy tắc 5.2 xử lý ở
`docs/PLAN.md` Phase **NN1b** (không viết lại stack - mục 8 điểm 5).

Mô hình mối đe dọa (STRIDE, ranh giới tin cậy, rủi ro chấp nhận): [`THREAT_MODEL.md`](THREAT_MODEL.md) - cập nhật trước khi viết
mã tính năng chạm mạng, dữ liệu hay quyền.

## Nền tảng theo giai đoạn

Loại sản phẩm: **đa nền tảng (máy tính + điện thoại)** - bảng `LANGUAGE_SELECTION.md` 5.3.

| Giai đoạn | Nền tảng | Trạng thái 02/12/2026 |
| --- | --- | --- |
| **GĐ1 (hiện tại)** | Windows + Android | Đã phát hành (bộ cài + zip Windows x64/ARM64, APK Android); winget đang chờ duyệt, Google Play chưa nộp |
| GĐ2 | Linux | **Đã phát hành trước** (AppImage, `.deb`/`.rpm` qua APT/RPM, tar.gz) - giữ nguyên, không gỡ (quy tắc 4) |
| GĐ3 | macOS | `.dmg` đã phát hành - giữ nguyên, đang dừng (ADR-0003) |
| Song song | iOS | Đang làm từ 27/12/2026, thử bằng `.ipa` tự ký, phát hành sau qua Apple Developer (`docs/adr/0009-ios-song-song-tep-ipa.md`) |

Lịch nền tảng (ADR-0009): iOS từ 27/12/2026 (chủ dự án ấn định, phiếu `HD-0289`)

- **Đang ở GĐ1.** Việc mới ưu tiên Windows + Android. Linux và macOS là bản đã có từ trước v11.0.0 (sản phẩm gốc đa
  nền tảng) - tiếp tục dựng/phát hành trong `release-lotus.yml` để người dùng hiện có không mất cập nhật; không thêm
  job CI mới cho macOS (quy tắc 3). iOS có `ios.yml`.
- Không đảo thứ tự giai đoạn: Linux/macOS phát hành sớm là di sản, không phải quyết định ưu tiên mới (không cần AKB
  `decision`).
- Khả năng chuyển nền tảng: lõi Rust không gọi API riêng hệ điều hành ngoài mô-đun có `cfg(target_os)` (Android SAF);
  định danh cài đặt đã chốt cho mọi nền tảng ở `docs/vi/PHAT-HANH.md` mục 1 (Phase TM7b xét đổi theo `TSUMIND_MIGRATION.md`
  0.5.1).

**Cổng sang GĐ2** (quy tắc 2 - đạt đủ mới coi Linux là việc ưu tiên):

- [ ] Phát hành ổn định trên kênh chính GĐ1: winget `tsumind.LotusShare` được gộp (HD-0217 thay PR cũ microsoft/winget-pkgs#478033) **và**
      Google Play bản chính thức (hoặc Microsoft Store)
- [ ] 0 lỗi mức cao đang mở (issue nhãn mức cao + `security.yml`/OSV)
- [ ] Đạt ngân sách tốc độ `LANGUAGE_SELECTION.md` 5.1 và cổng `APP_INTEGRITY.md` (phiếu `20261125-INT1`, Phase SEC3)
- [ ] `docs/THREAT_MODEL.md` đã viết và rà cho Linux (Phase NN1b)

**Cổng sang GĐ3**: như trên cho GĐ2 + có máy Mac và Apple Developer Program (dự kiến đầu 2027, `docs/vi/APPLE-IOS-MACOS.md`
mục 4), `THREAT_MODEL.md` rà cho sandbox macOS/iOS.

## Đường mạng của sản phẩm (ADR-0008, `network-egress.json`)

Dữ liệu người dùng chỉ đi trong mạng nội bộ (E4: khám phá multicast + HTTPS giữa thiết bị). Ra internet chỉ có:

| Đường | Máy chủ | Dùng cho |
| --- | --- | --- |
| E1 bản kê phiên bản | `tsumind.com` (bản kê chung có chữ ký, ứng dụng); `lotus.tsumind.com` (`/phien-ban-v2.json`, CLI) | Bắt buộc cập nhật, CLI kiểm bản mới |
| E2 tải gói đã ký | `github.com` (`releases/download`), chuyển hướng `release-assets.githubusercontent.com` | Cập nhật một chạm (ADR-0004 mục 2.8, `ALLOWED_HOSTS` lõi Rust) |
| Mở trình duyệt | `lotus.tsumind.com`, `tsumind.com` (quyền riêng tư), `www.apple.com` (điều khoản, chỉ macOS/iOS) | Người dùng bấm liên kết |

- Không tài khoản, telemetry, báo lỗi qua mạng, SDK mạng bên thứ ba. Android `allowBackup="false"` (không sao lưu đám mây HĐH); bỏ
  `usesCleartextTraffic` (truyền tệp đi qua Rust/Dart, không qua ngăn mạng Java).
- WebRTC qua internet TẮT lúc biên dịch và không ghim máy chủ tín hiệu/STUN; bật lại cần ADR E5 + chủ dự án duyệt.
- `scan_exclude` chỉ gồm công cụ chạy trên máy dựng, không vào gói phát hành: `tools/**` (quét OSV khi phát triển), `website/scripts/**`
  (sinh dữ liệu website lúc build), `cargokit/build_tool/**` (thông báo cài Rust khi dựng).

## Vị trí cài đặt và dữ liệu (`INSTALL_LOCATIONS.md`, `app-integrity.json` `install_scope: per-user`)

Ba loại thư mục thật theo mã hiện tại (chương trình thay được khi cập nhật; dữ liệu giữ qua mọi bản, gỡ cài đặt trên Windows không xoá (Android: hệ điều hành xoá hộp cát); bộ đệm xoá
được bất cứ lúc nào). Ứng dụng không ghi tệp nhật ký (nhật ký chỉ ra stdout khi chạy từ dòng lệnh).

| Nền tảng / kênh | Chương trình | Dữ liệu người dùng | Bộ đệm | Công cụ đóng gói |
| --- | --- | --- | --- | --- |
| Windows - bộ cài, winget (chạy chính bộ cài) | `%LOCALAPPDATA%\Programs\TsuMIND\Lotus Share` (`{userpf}`, Start Menu `TsuMIND`) | `%APPDATA%\TsuMIND\Lotus Share\settings.json` (khoá TLS, thiết bị tin cậy; `windows_settings_path.dart`, chép từ `%APPDATA%\Lotus Share` lần chạy đầu, chỗ cũ xoá ở TM11) | `%LOCALAPPDATA%\TsuMIND\Lotus Share\Cache\update` (gói cập nhật, `update_channel.dart`); tệp tạm khi truyền ở `%TEMP%` (`path_provider`) | Inno Setup theo người dùng (`support/scripts/compile_windows_exe-inno.iss`, `PrivilegesRequired=lowest`) |
| Windows - Scoop | `~\scoop\apps\lotus-share\<ver>` (Scoop tự đặt - ngoại lệ luật 5, mục 3: không vá công cụ) | như dòng trên | chỉ tệp tạm ở `%TEMP%` (Scoop tự tải bản mới) | Scoop manifest |
| Windows/Linux - bản di động (`.zip` / `.tar.gz`) | thư mục người dùng giải nén | `settings.json` cạnh tệp chạy (chỉ khi tệp này có sẵn - người dùng chọn chế độ di động, `shared_preferences_portable.dart`) | chỉ tệp tạm của hệ điều hành (không tự tải bản mới) | `release-lotus.yml` nén thư mục dựng |
| Android | hộp cát (`com.tsumind.lotusshare`; tới 26.12.2701 là `com.tsudev.lotusshare`) | hộp cát `shared_preferences` (`allowBackup="false"`) | `getCacheDir()`, gói cập nhật ở `cacheDir/update` (`UpdateInstaller.kt` chỉ nhận thư mục này) | Gradle APK |
| Linux (làm song song, ADR-0009) | AppImage do người dùng đặt; deb/rpm `/opt/lotus-share` (trình quản lý gói hệ thống) | `~/.local/share/com.tsudev.lotusshare/` (`shared_preferences_linux` theo `APPLICATION_ID`) - **lệch** bảng mục 2 (`$XDG_DATA_HOME/tsumind/lotus-share`), chuyển cùng đổi ID ở TM7b/Phase Linux | tệp tạm ở `$TMPDIR`, không có thì `/tmp` (`path_provider`) - **lệch** bảng mục 2 (`$XDG_CACHE_HOME/tsumind/lotus-share`), chuyển cùng lúc | appimage-builder; deb/rpm từ repo `linux-packages` |
| macOS (đã phát hành, dừng theo ADR-0009) | `/Applications/Lotus Share.app` | container hộp cát của Bundle ID | `Caches` của hộp cát | DMG |

- Thư mục cập nhật Windows tự dựng từ `%LOCALAPPDATA%`, không theo `CompanyName` của `path_provider` (test `dinh_danh_cai_dat_test.dart`).
- Không tiến trình nào chạy quyền quản trị từ thư mục người dùng ghi được (`INSTALL_LOCATIONS.md` 1B điểm 5): bộ cài chuyển bản theo máy
  nâng quyền bằng lệnh PowerShell nội dòng; công cụ chẩn đoán mạng `chan-doan-mang.ps1` truyền phần sửa tường lửa qua
  `powershell.exe -EncodedCommand`, chỉ nạp mô-đun hệ thống, không chạy lại chính tệp (KN-0061, test CI `support/scripts/kiem-chan-doan-mang.ps1`).

## Website sản phẩm

- **Host**: `https://lotus.tsumind.com` (Cloudflare Worker `lotus-share`, mã ở `website/`); host cũ giữ song song rồi
  chuyển hướng theo `TSUMIND_MIGRATION.md`.
- **Kiểu hero**: *ảnh chụp app lớn tràn phải* - bố cục chữ ký `trinh-dien` (`DESIGN_SYSTEM.md` 1.2.2): chữ + 2 nút bên
  trái, ảnh chụp thật màn hình Nhận (một ảnh cho Sáng, một cho Tối) tràn mép phải, hoạ tiết **cánh sen** tĩnh (SVG
  `CanhSen.astro`) phía sau. Không chuyển động; JavaScript chỉ đổi nhãn nút tải theo thiết bị.
- **Thứ tự khối trang chủ**: hero → "Ba bước là xong" (dải 3 bước đánh số ngang) → Tính năng (lưới bento) → Nền tảng (dải
  trạng thái 5 cột ngăn hairline + lệnh Scoop có nút Chép) → Riêng tư và an toàn → Câu hỏi thường gặp (`<details>` gốc, không
  JS) → Giấy phép và nguồn gốc → chân trang (khối "Thuộc hệ sinh thái TsuMIND", pháp lý).
- **Điểm nhấn riêng**: dải "Ba bước" (sản phẩm dùng ngay, không tài khoản); tên thiết bị tiếng Việt ("Sen Hồng Nhanh
  Nhẹn") trong ảnh chụp; trang `/download/` hiện một nút tải đúng thiết bị
  đang mở (nhận diện ở `website/public/theme.js`, chỉ trong trình duyệt; kiểm bằng `npm run check:thiet-bi`), bảng SHA-256 và lệnh cài nằm trong mục đóng sẵn; tiêu đề Quicksand + bo góc tròn
  (`tokens/products/lotus`).
- **Trang khác**: `/download/`, `/docs/`, `/changelog/` (nhật ký phiên bản), `/security/` + `/security/architecture/`,
  `/code-signing-policy/`, `/license/`, `/privacy/`, `/terms/`, `/phien-ban-v2.json` (bắt buộc cập nhật), `/phien-ban.json` (cho bản cũ), `/tai/*` (chuyển hướng tải).

**Đối chiếu `PRODUCT_POLICY.md` 5.1** (02/12/2026, cập nhật 09/12/2026 - Phase NN1c):

| Yêu cầu | Trạng thái |
| --- | --- |
| Hero có hình | Đạt |
| Tính năng | Đạt |
| Nền tảng + tải về ghi rõ trạng thái | Đạt - khối "Có trên Windows, Android, Linux"; macOS, iOS "Tạm dừng phát triển" (ADR-0009; Linux là ngoại lệ làm song song); lệnh Scoop có nút Chép, winget thêm khi được duyệt |
| Bảo mật và quyền riêng tư | Đạt (khối trang chủ + `/security/`) |
| Câu hỏi thường gặp | Đạt (trang chủ, 7 câu) |
| Nhật ký phiên bản | Đạt (`/changelog/`) |
| `/privacy`, `/terms` | Đạt - phần riêng của Lotus Share, dẫn về chính sách chung `tsumind.com`; bảng kết nối mạng đối chiếu `packages/core/src/update/versions.rs` |
| Khối hệ sinh thái | Đạt (chân trang) |
| CSP không `unsafe-inline` script, HSTS, `nosniff`, `frame-ancestors 'none'`, `Permissions-Policy` | Đạt (`public/_headers`) |
| `canonical`, Open Graph, `sitemap.xml` | Đạt |
| JSON-LD `SoftwareApplication`; `lang="vi"`, không `hreflang` | Đạt - JSON-LD trang chủ đủ trường `CERTIFICATION.md` 2.2; chỉ tiếng Việt theo ADR-0021 nên không `hreflang` |
| Ngân sách tốc độ (LCP ≤ 2,5 s, JS ≤ 170 KB) | Đạt - JS chỉ `theme.js` (vài KB). LCP trang chủ đo 09/12/2026 (Playwright Chromium, máy chủ tĩnh cục bộ với header production, CPU chậm 4x, mạng 1,6 Mbps / 150 ms, 3 lần): di động 1,4-2,0 s, máy tính 1,4-1,7 s (phần tử LCP là ảnh hero). Trước khi bỏ `loading="lazy"` ở ảnh hero chế độ Sáng: di động 2,2-2,8 s |
| Không SDK theo dõi bên thứ ba | Đạt |

Phase **NN1c** (`docs/PLAN.md`) đã bù các mục thiếu.
