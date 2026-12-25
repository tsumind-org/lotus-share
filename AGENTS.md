# AGENTS.md - Lotus Share

> **ĐỌC FILE NÀY ĐẦU TIÊN trong mọi phiên làm việc mới.**

## Phần A - Quy ước chung của hệ sinh thái (KHÔNG SỬA Ở ĐÂY)

Toàn bộ quy ước chung nằm trong bản sao chỉ-đọc tại
[`.standards/AGENTS.md`](.standards/AGENTS.md). `MUST` đọc file đó trước.

Bản quy ước repo này đang dùng: xem [`.standards-version`](.standards-version).

| Cần gì | Đọc file nào |
| --- | --- |
| Điểm vào, nguyên tắc chung | `.standards/AGENTS.md` |
| Quy trình phiên, khóa file, bàn giao | `.standards/docs/AGENT_PROTOCOL.md` |
| Bảo mật bắt buộc | `.standards/docs/SECURITY_BASELINE.md` |
| Quy tắc `.gitignore` | `.standards/docs/GITIGNORE_POLICY.md` |
| Nhánh, commit, PR, phát hành | `.standards/docs/GIT_WORKFLOW.md` |
| Đăng nhập, đăng ký, xác minh tài khoản | `.standards/docs/AUTH_AND_ACCOUNT.md` |
| Giao diện và token | `.standards/docs/DESIGN_SYSTEM.md` |
| Bảng bản ghi, bộ chọn số bản ghi | `.standards/docs/DATA_TABLE.md` |
| Logo, favicon, icon ứng dụng | `.standards/docs/BRAND_ASSETS.md` |
| tsumind.com, ảnh đại diện, trang hồ sơ | `.standards/docs/ECOSYSTEM_IDENTITY.md` |
| Cấu trúc thư mục | `.standards/docs/PROJECT_STRUCTURE.md` |
| Chọn ngôn ngữ, framework | `.standards/docs/LANGUAGE_SELECTION.md` |
| Hạ tầng 0 đồng | `.standards/docs/FREE_TIER_STACK.md` |
| Trình soạn thảo nội dung | `.standards/docs/RICH_TEXT_EDITOR.md` |
| Tìm kiếm và lọc tiếng Việt | `.standards/docs/SEARCH_AND_FILTER.md` |
| Kiểm thử và chất lượng mã | `.standards/docs/TESTING_QUALITY.md` |
| Khả năng truy cập | `.standards/docs/ACCESSIBILITY.md` |
| Chính sách sản phẩm (không quảng cáo, không nhận góp tiền, ngôn ngữ + giao diện theo hệ thống) | `.standards/docs/PRODUCT_POLICY.md` |
| Nộp kho ứng dụng (Microsoft Store, Google Play, App Store) | `.standards/docs/STORE_SUBMISSION.md` |

`MUST NOT` sửa bất kỳ file nào trong `.standards/`. Cần đổi quy ước thì mở đề
xuất tại repo `tsumind-standards` theo `.standards/docs/SYNC.md` mục 1.

## Phần B - Riêng của repo này

### B.1. Repo này là gì

- **Loại**: ứng dụng đa nền tảng (Windows, macOS, Linux, Android, iOS) + công cụ dòng lệnh + website sản phẩm
- **Stack**: Flutter/Dart (giao diện) trên lõi Rust (giao thức, HTTPS, mã hóa); Apache-2.0, sản phẩm độc lập từ 2.0
  (giao thức, cấu hình, định danh riêng). Kiến trúc: [`docs/KIEN-TRUC-KY-THUAT.md`](docs/KIEN-TRUC-KY-THUAT.md); bảo mật:
  [`docs/vi/KIEN-TRUC-BAO-MAT.md`](docs/vi/KIEN-TRUC-BAO-MAT.md)
- **Mức phân loại dữ liệu cao nhất**: D3 (tệp người dùng truyền giữa các thiết bị; khóa TLS riêng của thiết bị)
- **Người liên hệ khi có sự cố**: team `@tsumind-org/chu-so-huu` (tài khoản chủ dự án `tsumind-dev`)
- **Trang sản phẩm**: `https://lotus.tsumind.com` (mã nguồn ở `website/`)
- **Nền tảng theo giai đoạn** (`LANGUAGE_SELECTION.md` 5.3): GĐ1 Windows + Android → GĐ2 Linux → GĐ3 macOS/iOS; đang ở GĐ1
  (Linux + macOS đã phát hành từ trước - giữ nguyên); cổng chuyển ở `docs/ARCHITECTURE.md`
- **Website sản phẩm** (`PRODUCT_POLICY.md` 5.1): `lotus.tsumind.com`; bố cục khai ở `docs/ARCHITECTURE.md`
- **Token nền tảng** (SECURITY_BASELINE 12.6, ADR-0003; chỉ Cloudflare Worker `lotus-share` + custom domain trên zone dùng
  chung `tsumind.com`/`tsudev.com`; `account_id` ghim ở `website/wrangler.jsonc`): <!-- TMNC-EXCEPTION: zone cũ tới TM11 -->
  tầng 0 = workflow `website-deploy.yml`, environment `production` (chỉ `main`), secret `CLOUDFLARE_API_TOKEN` riêng repo;
  tầng 1 = `~/.config/tsumind/cloudflare-tsumind-workers.env` (Workers Scripts Edit; Workers Routes Edit + Zone Read trên 2
  zone; hạn <= 30 ngày; tạo bằng `scripts/nhap-token-cloudflare.sh`); tầng 2 = KHÔNG (Workers không cô lập theo dự án, zone
  dùng chung). `lotus-share-cloudflare.env` chỉ là chuyển tiếp tới khi có tầng 1, rồi thu hồi. `MUST NOT` dùng `cloudflare.env`.

### B.2. Chạy trong 5 phút

Flutter ghim ở `.fvmrc` (3.50.3). Máy này cài sẵn tại `~/.local/share/flutter-sdk` (không dùng fvm):

```bash
export PATH=$HOME/.local/share/flutter-sdk/bin:$PATH
cd app && flutter pub get
dart run slang                         # sinh lại mã dịch sau khi sửa assets/i18n/*.json
flutter analyze && flutter test        # cổng kiểm Dart
cd .. && python3 -I tools/check_i18n_vi.py   # bản dịch tiếng Việt đủ khóa, đúng tham số
(cd packages/core && cargo test --features full)
```

Sau `dart run slang`, chạy `python3 -I tools/fix_slang_format.py` (dấu `;` cuối enum về dòng riêng), tránh diff nhiễu.

### B.3. Ranh giới sở hữu file

| Vùng | Chủ sở hữu |
| --- | --- |
| `app/lib/config/fork_config.dart` (tên, URL, ngôn ngữ mặc định, máy chủ) | Chủ dự án - mọi thay đổi cần duyệt |
| `app/assets/i18n/vi.json`, nhóm khóa `lotus` trong `en.json` | Agent/người dịch; giữ đồng bộ khóa với `en.json` |
| `website/` | Agent website |
| Giao thức mạng (cổng, nhóm multicast, `/api/lotus/`, định dạng gói tin) | Chủ dự án - đổi là thay đổi phá vỡ, phải nâng `toiThieu` ở `website/public/phien-ban-v2.json` |
| `website/public/phien-ban-v2.json` + `phien-ban.json` (bắt buộc cập nhật) | Chủ dự án duyệt khi nâng `toiThieu` |
| `packages/vendor/` | Phụ thuộc chép nguyên văn; sửa thì ghi chú `lotus-share:` |
| Phần còn lại | Agent |

### B.4. Điểm lệch chuẩn đã biết

| Lệch ở đâu | Vì sao | Kế hoạch |
| --- | --- | --- |
| Tên nội bộ `localsend_app`, `localsend_isolates`, crate `localsend`, package Kotlin `org.localsend.localsend_app`, tên kênh nền tảng | Người dùng không thấy; đổi cần build thử mọi nền tảng (cầu nối Rust-Flutter sinh mã) | Đổi trong task riêng (logs/STATE.md); định danh cài đặt đã riêng: `docs/vi/PHAT-HANH.md` mục 1 |
| Tên gói `lotus-share` (Scoop, Homebrew, APT, RPM; winget `tsumind.LotusShare`) thay khuôn `tsumind-<ten>` (PACKAGING.md mục 2) | Đổi tên sản phẩm 12/11/2026 (chủ dự án). Tên cũ `tsudev-lotus` vẫn nhận bản mới: APT gói chuyển tiếp, RPM Provides+Obsoletes, cask/manifest tên cũ deprecate (CI kiểm nâng cấp thật) | Đề xuất ở `tsumind-standards` phiếu `logs/handover/20261112-02_de-xuat-ten-goi-thuong-hieu-rieng.md`; ngoại lệ ghi đích danh `tenRieng` ở `linux-packages/products.json` |
| AppImage + `.zsync` giữ tên `lotus-share-<ver>-linux-<x86-64\|arm-64>.AppImage` thay khuôn `{tên-gói}_{ver}_{os}-{arch}` (VERSIONING v3) | AppImage đã cài nhúng thông tin cập nhật zsync dò theo mẫu tên cũ; đổi tên là AppImageUpdate im lặng không thấy bản mới (phiếu `logs/handover/20261117-V1_*` mục 6) | Giữ vĩnh viễn hoặc đến khi mọi AppImage đã cài mang thông tin cập nhật mới (cần phát hành song song tên cũ >= 1 năm) |
| Không ghi "Dựa trên LocalSend x.y.z" ở Release notes / Giới thiệu (VERSIONING v3, mục bản fork) | Quyết định chủ dự án 12/11/2026 (B.5): sản phẩm độc lập; ghi công gốc ở LICENSE + NOTICE (Giới thiệu > Giấy phép) theo Apache-2.0 mục 4. Từ 10/12/2026 (phiếu BQ1, chủ dự án chốt) trang `/ban-quyen/` website ghi rõ đồng tác giả + người đóng góp của dự án gốc LocalSend | Giữ cho Release notes / Giới thiệu; nếu chuẩn bắt buộc thì đề xuất ngoại lệ ở `tsumind-standards` |
| 26.12.2502 phát hành khi chưa đọc bản kê chung có chữ ký và chưa kiểm lại khi đang chạy (APP_INTEGRITY 2.1-2.2, 8.1) | Bản vá bảo mật chờ quá hạn; chủ dự án ủy quyền agent chọn phương án (ADR-0004 mục 3) | Làm ở bản kế, ưu tiên cao (`logs/STATE.md`) |
| Cập nhật một chạm Windows dùng Inno theo người dùng + mô tả gói ký, không Velopack; bản qua winget tự cập nhật bằng chính bộ cài thay `winget upgrade` (APP_INTEGRITY 2.7 bảng kênh) | Inno đã có ở mọi kênh, winget chỉ chạy bộ cài này và đọc cùng khoá gỡ cài đặt HKCU; an toàn dựa vào mô tả gói ký (2.7.1) như nhau (ADR-0004 mục 2.4) | Giữ; manifest winget chuyển `Scope: user` CÙNG bản phát hành đầu có Inno theo người dùng |
| Logo riêng Lotus Share làm icon/favicon thay dấu hiệu chung TsuMIND (BRAND_ASSETS mục 12.3) | Quyết định chủ dự án 11/11/2026: mỗi sản phẩm có điểm nhấn riêng | Đề xuất ở `tsumind-standards` phiếu `logs/handover/20261112-01_de-xuat-logo-rieng-tung-san-pham.md` (đã bổ sung Lotus Share); chân trang website vẫn ghi `© TsuMIND` |

### B.5. Việc riêng của repo cần biết trước khi sửa

- **Không còn gộp mã LocalSend** (từ 12/11/2026, quyết định chủ dự án): không có remote `upstream`, không tham chiếu
  giao thức/cấu hình/thương hiệu LocalSend (ngoại lệ: ghi công ở trang `/ban-quyen/`, phiếu BQ1; mã GHSA + bản gốc đã rà
  ở `docs/upstream-advisories.json`, phiếu HD-0222). Lỗ hổng trong mã bắt nguồn từ đó: tự vá. Workflow `advisory-goc.yml` kiểm
  hai lần mỗi tuần, có mục mới thì mở issue nhãn `bao-mat-goc`: rà, vá hoặc ghi lý do, thêm vào danh sách trong cùng PR rồi đóng issue.
- **Giao thức riêng** từ 2.0: cổng 53420, nhóm multicast `224.0.0.168` / `ff12::1075:5ea0`, API `/api/lotus/v2/`
  (`docs/vi/KHAM-PHA-THIET-BI.md`). Bản 1.x không nói chuyện được với 2.x.
- **Hợp đồng giao thức cho client khác trong hệ** (TsuFiles): `docs/GIAO-THUC-LOTUS-V2.md` + mẫu `docs/giao-thuc-mau/`
  (test `packages/core/tests/protocol_samples.rs`). Đổi DTO/đường dẫn/cổng/vân tay => sửa đặc tả + mẫu CÙNG PR; đổi phá
  vỡ => `/api/lotus/v3/` và phiếu cho tsufiles TRƯỚC khi phát hành. UDP 53420 dùng chung được (`SO_REUSEADDR`), TCP 53420
  là của riêng Lotus Share.
- **Bắt buộc cập nhật**: ứng dụng đọc `https://lotus.tsumind.com/phien-ban-v2.json` (nguồn ở `website/public/`; `phien-ban.json` chỉ cho bản cũ, số nhân 10),
  so số build; xem `docs/vi/CAP-NHAT-BAT-BUOC.md`.
- Mã sinh tự động `app/lib/gen/` ĐƯỢC commit. Sửa JSON dịch xong phải `dart run slang`; CI
  `fork-ci.yml` chặn nếu mã sinh lệch nguồn.
- Không bao giờ chép khóa riêng, keystore Android, chứng thư ký mã vào repo (`/secrets` đã ignore).
- LICENSE giữ nguyên văn (kể cả dòng bản quyền gốc - Apache-2.0 mục 4c bắt buộc giữ thông báo bản quyền trong mã
  nguồn); NOTICE + LICENSE hiện trong ứng dụng ở Giới thiệu > Giấy phép và bản quyền (`app/assets/legal/`, test
  `legal_assets_test.dart` chặn lệch). Ghi công bổ sung DUY NHẤT ở trang `/ban-quyen/` website (phiếu BQ1, chủ dự án chốt
  10/12/2026): tác giả TsuMIND, đồng tác giả = tác giả repo gốc `localsend/localsend`, người đóng góp cả hai repo, các phiên bản -
  bản chụp `website/src/data/ban-quyen.json` do `website/scripts/ban-quyen-github.mjs` sinh, workflow `ban-quyen.yml` kiểm hằng tuần, lệch thì mở issue nhãn
  `ban-quyen` - agent chụp lại trên máy (`npm run chup:ban-quyen`) và mở PR bằng danh tính máy.
  Không thêm ghi công ở chỗ khác.
- Hướng dẫn kỹ thuật (isolate, lõi Rust, FOSS build): `docs/KIEN-TRUC-KY-THUAT.md`.
- Định danh cài đặt (`com.tsudev.lotusshare`, `lotus_share`, AppId Inno) và quy trình phát hành, khóa ký: `docs/vi/PHAT-HANH.md`.
  Khóa ký APK nằm ngoài repo (`~/.config/lotus-share/keys/`); KHÔNG BAO GIỜ commit.
- Logo/icon: thay `support/brand/lotus-share/logo-source.png` -> `tools/prepare_brand.py` (tách nền, bản 1024, WebP/AVIF,
  màu nhấn) -> `tools/gen_icons.py` (icon mọi nền tảng) -> `website/scripts/brand_assets.py` (favicon, OG). Không sửa tay tệp icon.
- CLI giao diện tiếng Việt viết thẳng trong chuỗi Rust (`cli/src/`); tên lệnh `lotus-share-cli`.
