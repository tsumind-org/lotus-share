# PLAN.md - Kế hoạch theo Phase của Lotus Share

> Nguồn sự thật cho chu trình Phase (`~/.claude/CLAUDE.md`, `.standards/docs/AGENT_PROTOCOL.md` mục 4.1-4.3).
> Mỗi ngữ cảnh làm MỘT Phase; xong thì đánh `[x]`, cập nhật `logs/STATE.md`, commit, dừng.
> Hàng đợi việc 👤 (chủ dự án) và việc theo dõi dài hạn vẫn ở `logs/STATE.md`.

## Phase TM7a - Đổi tên TsuDEV → TsuMIND: hiển thị, mã, logo, cổng CI (phiếu `20261130-TM7` B0-B7, `20261201-TM7XR`)

- [x] B0: đồng bộ bộ quy ước v5.0.0 → **v10.10.0** (hai lượt, MANIFEST khớp)
- [x] B1: kiểm kê - trước 952 dòng `check-naming` (full), sau 0 dòng ngoài `allowlist-legacy.txt`/`TMNC-EXCEPTION`
- [x] B2: `allowlist-legacy.txt` (BRE, nhóm theo điều kiện mở khoá)
- [x] B3: chữ hiển thị TsuDEV → TsuMIND (app i18n, Giới thiệu, bản quyền, website, README, tài liệu, metadata gói)
- [x] B4: khoá i18n `tsudev.*` → `lotus.*` (en + vi, sinh lại slang); chú thích `tsudev-standards` → `tsumind-standards`
- [x] B5: chân trang website dùng logo ngang TsuMIND (Sáng/Tối) + "Thuộc hệ sinh thái TsuMIND"; og-image sinh lại
- [x] B6: không còn `/home/devtsuitstmy`
- [x] B7: CI `fork-ci.yml` chạy `NAMING_LEGACY=full NAMING_STRICT=1 .standards/scripts/check-naming.sh`
- [x] Token bản sắc v10 (nền Sáng `#EEF1F5`, tím chỉnh tương phản) cho app + website
- [x] ACC1R mục 2: vai trò ký mã `@tsumind-tsudev`; bộ lọc Sponsors chỉ nhận tài khoản chủ dự án

Nghiệm thu: `flutter analyze` + `flutter test`, website build + a11y + theme 0 lỗi, `check-standards.sh` đạt,
`check-naming.sh` chế độ nghiêm thoát 0; PR gộp. **ĐẠT 01/12/2026** - #126, deploy Version `d475eb74`.

## Phase TMD1 - `lotus.tsumind.com` + B9 (phiếu `20261201-TMD1`)

> **XONG 02/12/2026:** PR #130 #131 #133; deploy bằng token dự án, `check-hosts.sh lotus` ĐẠT (200 = host cũ, chứng chỉ, header).

- [x] 👤/token: tệp `~/.config/tsumind/lotus-share-cloudflare.env` (`CLOUDFLARE_API_TOKEN` + `CLOUDFLARE_ACCOUNT_ID`, quyền
      `Workers Scripts:Edit` tài khoản + `Workers Routes:Edit` + `DNS:Edit` trên zone `tsudev.com` VÀ `tsumind.com`) - chủ dự án tạo 02/12 (hạn 90 ngày)
- [x] `scripts/deploy-website.sh` nạp token dự án, `--kiem` chỉ-đọc (whoami, account_id ghim) trước khi ghi
- [x] `website/wrangler.jsonc` `routes`: khai ĐỦ `lotus.tsudev.com` + `lotus.tsumind.com` trong cùng lần deploy (deploy đồng bộ đè)
- [x] Kiểm `~/projects/tsumind-infra/scripts/check-hosts.sh lotus`: mã giống host cũ, chứng chỉ, 4 header
- [x] B9: gom URL site về một chỗ (`noi-dung.ts`/`astro.config.mjs`/`fork_config.dart`/`update_check.dart`/CLI), bật canonical,
      og:url, sitemap, robots, og-image sang `lotus.tsumind.com`; app/CLI đọc `phien-ban.json` host mới, dự phòng host cũ
- [x] Danh sách miễn trừ 301 gửi phiên điều phối: `/phien-ban.json`, `/tai/*`, `/tai-ve/`, `/.well-known/security.txt`
- [x] Đổi tên check bắt buộc `Website lotus.tsudev.com (build + kiểm tra)` theo `TSUMIND_MIGRATION.md` 0.6.3 (PR riêng +
      phiếu cho phiên điều phối sửa ruleset), gộp cùng `Cổng kiểm quy ước tsudev` → tên trung tính (`Quy ước`)
- [x] Gỡ mẫu nhóm 3 khỏi `allowlist-legacy.txt` (trừ dòng song song có `TMNC-EXCEPTION`)

## Phase TK1 - Token nền tảng theo ADR-0003 (phiếu `20261202-TK1-ADR3`)

> **XONG 02/12/2026**: PR #135 #136; tầng 1 + tầng 0 chạy thật; deploy kiểm chứng Version `30acc2ff` (2 host 200); `Website deploy` CI chạy xanh
> (bỏ qua có ghi chú vì chưa có secret). Mục 👤 cuối (thu hồi `lotus-share-cloudflare.env`) xong 02/12 - Phase đóng.

- [x] Đồng bộ `.standards/` v10.10.0 → **v10.11.0** (ADR-0003)
- [x] Kiểm kê chỗ đọc token: chỉ `scripts/deploy-website.sh` + `scripts/nhap-token-cloudflare.sh` (Cloudflare); không workflow nào
- [x] Xếp tầng (ghi ở `AGENTS.md` B.1): tầng 0 CI, tầng 1 `cloudflare-tsumind-workers.env`, tầng 2 KHÔNG (Workers + zone dùng chung);
      đo 02/12: `cloudflare-tsumind-pages.env` không có quyền Workers/zone => cần nhóm `workers` riêng
- [x] Script deploy đọc tầng 0 → tầng 1 → chuyển tiếp tệp cũ (cảnh báo); ghim `account_id`; `--kiem` ĐẠT
- [x] Tầng 0: `.github/workflows/website-deploy.yml` (sau "Kiểm tra bản fork" xanh trên main, environment `production` chỉ `main`,
      action ghim SHA; chưa có secret => bỏ qua có ghi chú); environment `production` đã tạo
- [x] HT1: báo phiên điều phối dòng sổ hạn thiếu (`lotus-share-cloudflare.env`) + tầng 1 cần tạo
- [x] 👤 Token tầng 1 `cloudflare-tsumind-workers.env` (`--kiem` báo tầng 1, hạn 01/01/2027) + secret tầng 0 environment
      `production`; deploy CI đầu tiên run 46808837609 ĐẠT (Version `cb5dbc0a`, 2 host 200)
- [x] 👤 Thu hồi token cũ `lotus-share-deploy` + xoá `~/.config/tsumind/lotus-share-cloudflare.env` (chủ dự án xoá tệp 02/12)

## Phase NN1 - Đồng bộ quy ước v11.1.0: nền tảng theo giai đoạn, website sản phẩm (phiếu `20261202-NN1`)

- [x] Đồng bộ `.standards/` v10.11.0 → **v11.1.0** (hai lượt, MANIFEST khớp); `tools/gen_product_tokens.py` sinh lại
- [x] `docs/ARCHITECTURE.md` mới: "Nền tảng theo giai đoạn" (đa nền tảng; GĐ1 Windows + Android, đang ở GĐ1; Linux/macOS đã
      phát hành giữ nguyên; cổng sang GĐ2/GĐ3) + "Website sản phẩm" (hero ảnh chụp app tràn phải, thứ tự khối, đối chiếu 5.1)
- [x] `AGENTS.md` B.1: 2 dòng "Nền tảng theo giai đoạn", "Website sản phẩm"
- [x] Đối chiếu 6 quy tắc `LANGUAGE_SELECTION.md` 5.2 → khoảng trống thành Phase NN1b; thiếu khối/kỹ thuật website 5.1 → Phase NN1c
- [x] Không thêm/gỡ job CI (giữ `apple.yml`, job Linux/macOS trong `release-lotus.yml`)

Nghiệm thu: `check-standards.sh` đạt, `check-naming.sh` nghiêm thoát 0, CI xanh; PR gộp.

## Phase NN1b - Khoảng trống ngôn ngữ mạnh + kiến trúc bảo mật (`LANGUAGE_SELECTION.md` 5.2, phiếu `20261202-NN1`)

Đối chiếu 02/12/2026. Không viết lại stack (mục 8 điểm 5); mỗi mục bật "cảnh báo = lỗi" là **PR riêng** sau khi sửa hết cảnh báo.

- [x] Quy tắc 5: `docs/THREAT_MODEL.md` (STRIDE) cho khám phá thiết bị (UDP multicast), HTTPS `/api/lotus/v2/`, nhận tệp,
      clipboard/văn bản, bắt buộc cập nhật, website; tổng hợp từ `docs/vi/KIEN-TRUC-BAO-MAT.md`, không chép trùng. Làm TRƯỚC
      mã C1 (QR, Phase LS1)
- [x] (PR #143, gộp 09/12) Quy tắc 3: crate lõi `packages/core` + `cli` chưa `#![forbid(unsafe_code)]` - 3 khối `unsafe` `File::from_raw_fd` (Android
      SAF, đã có `// SAFETY:`) ở `crypto/hash.rs`, `model/transfer.rs`, `http/server/common/save.rs` ⇒ gom vào một mô-đun FFI
      `android_fd` có `#[allow(unsafe_code)]`, phần còn lại `forbid`/`deny(unsafe_code)`; build thử Android
- [x] (PR #144, gộp 09/12) Quy tắc 3: thêm `cargo deny` (hoặc `cargo audit`) cho `packages/core` + `cli` trong CI (hiện có `tools/osv_scan.py` +
      clippy `-D warnings` - giữ)
- [x] (PR #149, gộp 09/12) Quy tắc 2: fuzz bộ phân tích dữ liệu không tin cậy (`cargo-fuzz`: DTO giao thức `/api/lotus/v2/` JSON, gói multicast
      khám phá, tên tệp/đường dẫn nhận); chạy định kỳ (workflow lịch) + test tệp/gói hỏng
- [x] (PR #145, gộp 09/12) Quy tắc 4: `flutter analyze --fatal-infos` trong `ci.yml` (sửa hết info trước, PR riêng)
- [x] (PR #146, gộp 09/12) Quy tắc 1 + 4: `website/tsconfig.json` (`astro/tsconfigs/strictest` hoặc `strict` + `noUncheckedIndexedAccess`) + `astro check`
      trong CI; script `website/scripts/*.mjs` chuyển TS hoặc `// @ts-check`
- [x] (PR #147, gộp 09/12) Quy tắc 1: script Python sống > 3 tháng (`tools/*.py`) ⇒ `mypy --strict`/pyright strict trong CI (hoặc ghi lý do miễn)
- [x] (PR #148, gộp 09/12) Quy tắc 6: giao thức v2 có số phiên bản (`/api/lotus/v2/`, trường `version` DTO) nhưng chưa khai tên thuật toán (vân tay
      SHA-256, TLS) ⇒ ghi vào `docs/GIAO-THUC-LOTUS-V2.md`; giao thức/định dạng MỚI (QR `lotus://connect` ADR-0002) mang
      `v=` + tên thuật toán. Đổi phá vỡ ⇒ `/api/lotus/v3/` + phiếu tsufiles (AGENTS.md B.5)

Nghiệm thu: mỗi mục có PR riêng xanh; `THREAT_MODEL.md` được tham chiếu từ `docs/ARCHITECTURE.md`.

## Phase NN1c - Website đủ khối bắt buộc (`PRODUCT_POLICY.md` 5.1, phiếu `20261202-NN1`)

- [x] Khối nền tảng + tải về ghi rõ trạng thái: "Có trên Windows, Android, Linux"; macOS, iOS "Tạm dừng phát triển" (ADR-0009 thay
      chữ "Sắp có"); dòng hero và thẻ bento bỏ macOS/iOS
- [x] Khối Câu hỏi thường gặp (trang chủ hoặc `/hoi-dap/`)
- [x] `/privacy` + `/terms` theo `LEGAL_COMPLIANCE.md` (app không thu dữ liệu; website không theo dõi)
- [x] JSON-LD `SoftwareApplication`; không `hreflang` (ADR-0021: chỉ tiếng Việt - không cần 👤 quyết)
- [x] Đo LCP (Lighthouse/Playwright) ≤ 2,5 s, ghi số đo vào `docs/ARCHITECTURE.md`
- [x] Giữ kiểu hero + bố cục khác sản phẩm khác (đối chiếu `logs/NN1_TRACKER.md` của bộ quy ước)

Nghiệm thu: website build + a11y + theme 0 lỗi; `check-hosts.sh lotus` đạt sau deploy.

## Phase TM7b - Định danh cài đặt và kênh gói (B8, B10, phiếu `20261201-DL1`)

Điều kiện: Phase TMD1 xong (kênh cập nhật trên `*.tsumind.com`).

- [x] Quyết định theo DL1 (09/12/2026): Windows `CompanyName` -> `TsuMIND` KHÔNG cần bước chép (cài đặt + khoá TLS ở
      `%APPDATA%\Lotus Share\settings.json` tự dựng, portable cạnh `.exe`; không plugin nào dùng `%APPDATA%\<CompanyName>`);
      Linux `APPLICATION_ID` + macOS/iOS bundle GIỮ vĩnh viễn; **Android `applicationId` -> `com.tsumind.lotusshare`** (👤 chủ
      dự án chọn 09/12, theo bảng B8 chuẩn)
- [x] Test chặn hồi quy `app/test/unit/config/dinh_danh_cai_dat_test.dart` (CompanyName, cấm hàm thư mục phụ thuộc CompanyName,
      ID Linux/macOS giữ); khoá ký/updater/keystore không đổi (`git diff` rỗng)
- [x] Android A - bản cầu nối (26/12/2026, nhánh `feat/tm7b-android-cau-noi`, ADR-0004 mục 2.10): tên gói mới đọc từ APK đã ký, không thêm trường ở
      `phien-ban.json`; modal: Xuất dữ liệu → Cài bản mới → Mở bản mới → Gỡ bản cũ. Không có "Để sau" vì có bản mới là khoá (APP_INTEGRITY I2).
      Thử trên máy ảo Android 14 + 16 ĐẠT 26/12 (run 51838470475, 8/8): cài, huỷ, bỏ màn xác nhận 60 giây, về nền ngay sau khi bấm cài, mở bản mới, gỡ
      bản cũ, gói giả trùng tên ký khoá lạ, chưa cho phép nguồn cài, cập nhật thường cùng tên gói. Sửa một lỗi: Thử lại đưa màn cài cũ của Android lên
      (#253). Thấp, để sau: hỏi lại khi bấm Gỡ bản cũ mà chưa xuất dữ liệu
- [ ] Android B - đổi `applicationId` `com.tsumind.lotusshare` (khoá ký MỚI, ADR-0008). Mã, test và tài liệu viết xong 30/12/2026 trong PR #254; còn: test đạt đủ (STATE), rà opus, gộp, phát hành, thử nâng từ 26.12.2701
      trên máy ảo và ghi chú phát hành trong `CHANGELOG.md`. Đã đổi: `ANDROID_CERT_SHA256`;
      `PACKAGE` + `KEY_ALIAS` ở `tools/ky_apk.py` và alias bước ký thử (`lotus-share`); giữ `tools/day-khoa-ky-android.sh` của #255; `dinh_danh_cai_dat_test.dart`;
      chú thích ở `UpdateInstaller.kt`, `app-integrity.json`; `/tai-ve/` (hai vân tay, tên gói, dặn xuất dữ liệu); `PHAT-HANH.md`, `ARCHITECTURE.md`, ADR-0004 mục 2.6;
      app mới thấy gói cũ ⇒ nhắc một lần nhập Sao lưu + gỡ bản cũ; ghi chú phát hành + trang Tải về dặn máy chưa qua bản cầu nối xuất dữ liệu trước
      Lúc phát hành Android B: giữ `phien-ban-v2.json` ở bản cầu nối 26.12.2701 cho tới khi 26.12.2502 gần như không còn, vì 2502 đọc tệp này và không cài được
      gói tên mới (đánh đổi: Windows 2502 cập nhật hai lần, CLI chậm được nhắc)
- [ ] 👤 Cửa hàng: listing mới nếu đổi `applicationId` (không tự gỡ listing cũ)
- [ ] (nhóm 5 đã gỡ khỏi `allowlist-legacy.txt` 15/12) nhóm 4 thu về đúng tệp Linux/macOS/iOS giữ vĩnh viễn sau Android B

## Phase CN2 - Cập nhật một chạm + vị trí cài/dữ liệu `TsuMIND` (`APP_INTEGRITY.md` 2.2/2.7/2.7.1, `INSTALL_LOCATIONS.md`, phiếu KN-0049)

Chỉ đạo chủ dự án 09/12/2026 (ủy quyền tự chọn giải pháp): có bản mới ⇒ app đã cài hiện yêu cầu cập nhật; bấm cập nhật ⇒ tự tải + tự
cài đúng bản cho hệ điều hành/kiến trúc; chặn bản bị can thiệp; mọi thứ ở chỗ mang tên `TsuMIND`. Giới hạn nói thật (`APP_INTEGRITY.md`
mục 0): không có chặn "tuyệt đối" trên máy người dùng - điều bảo đảm được là bản bị sửa không nhận cập nhật trong app, gói cài luôn
được kiểm chữ ký, không hạ cấp. Làm TRƯỚC Android A của TM7b (cầu nối dùng chung luồng cài Android).

- [x] Thiết kế + `docs/THREAT_MODEL.md` (mục cập nhật): khoá ký mô tả gói (2.7.1); khoá công khai ghim trong app; chống hạ cấp; tệp tạm
      + xoá khi lỗi/huỷ - `docs/adr/0004-cn2-cap-nhat-mot-cham.md`, THREAT_MODEL mục 2.5 (09/12/2026)
- [x] (09/12/2026, agent chạy `--uy-quyen` theo uỷ quyền chủ dự án; không sao lưu - mất secret ⇒ xoay bằng bản ghim hai khoá) Chủ dự án chạy `scripts/tao-khoa-updater.sh` (Environment `release`, secret `LOTUS_UPDATER_KEY`, `data/updater/jwks.json`) - agent
      không tạo/xoay khoá ký; trước đó app fail closed (chỉ Tải thủ công)
- [x] Lõi Rust `packages/core/src/update/` (feature `update`): kiểm mô tả gói + tải + băm, test 2.7 (a)-(f) mức lõi; cầu nối FRB
      (nhánh `feat/cn2-loi-update`, 09/12/2026: `RsUpdater` giữ gói đã kiểm + handle; chạy bộ cài làm ở mục Windows; `network-egress.json`
      chưa có trong repo - khai host E2 cùng NB1R, trước khi giao diện gọi luồng này)
- [x] Phát hành: workflow ký mô tả gói (`version`, tên tệp, kích thước, SHA-256 theo hệ điều hành/kiến trúc) đặt cạnh tệp Release
      (10/12/2026: job `ky-mo-ta-goi` + `tools/ky_mo_ta_goi.py`, đích ở `data/updater/dich.json` có test Rust khớp `Target::ALL`; mẫu ký
      bằng khoá thử `sk(7)` trùng byte giữa test Python và test lõi `mau_tu_cong_cu_ky`. Chạy thật lần đầu ở bản thẻ kế)
- [x] Windows: bộ cài Inno theo người dùng (`PrivilegesRequired=lowest`, `{userpf}\TsuMIND\Lotus Share`, nhóm Start Menu `TsuMIND`), chuyển
      bản cài cũ (theo máy: một bước nâng quyền gỡ + tường lửa; theo người dùng `{userpf}\Lotus Share`: gỡ ngầm) không mất cài đặt, ghi lại khoá
      Run + lối tắt Gửi tới; cập nhật ngầm không bao giờ hỏi UAC. Kiểm cài thật trên runner: job CI `inno` + `support/scripts/kiem-bo-cai-windows.ps1`
      (10/12/2026)
- [x] Windows phía app: cập nhật ngầm `/VERYSILENT /SUPPRESSMSGBOXES` rồi tự mở lại; bản cài qua winget/Scoop ⇒ gọi ngầm trình quản lý gói;
      bản portable ⇒ chỉ báo + Tải thủ công (làm cùng mục Modal) (15/12/2026, nhánh `feat/cn2-modal-cap-nhat`: lõi tự chạy bộ cài khi còn giữ
      handle `RsUpdater.install_windows`, Scoop `run_scoop_update` lệnh hằng; nhận biết kênh `app/lib/util/update_channel.dart`; Inno `[Run]`
      `Check: MoLaiSauCapNhat` + chống hạ cấp lần hai - CI `inno` ca 6, 7)
- [x] Phiếu HD-0068 (10/12/2026): sync 13.74.0; cổng thoát 0; `app-integrity.json` (`silent_update` = `na` tới khi modal xong - đổi `true` +
      `update_gate.silent_test` cùng PR modal); `release-lotus.yml` job `prepare` gọi `scripts/cong-cai-dat.sh` (tải cổng theo commit ghim, kiểm
      SHA-256 với MANIFEST - bộ quy ước chưa đồng bộ tệp, phiếu LO-0033)
- [x] Dữ liệu Windows `%APPDATA%\Lotus Share` -> `%APPDATA%\TsuMIND\Lotus Share` (chép lần chạy đầu, giữ chỗ cũ tới TM11,
      `INSTALL_LOCATIONS.md` mục 6) + test nâng cấp; mở rộng `dinh_danh_cai_dat_test.dart` (cấm `SharedPreferencesAsync`/`WithCache`, quét
      `packages/localsend_isolates/lib` - góp ý rà #160) (10/12/2026: `windows_settings_path.dart`, tệp dấu `da-chuyen`, chép lỗi thì
      dùng tiếp chỗ cũ; xoá bản cũ ở TM11)
- [x] Android APK: tải đúng ABI, kiểm SHA-256 + chứng thư APK trùng vân tay ghim TRƯỚC khi giao `PackageInstaller` (session API)
      (10/12/2026: `UpdateInstaller.kt` + `util/native/android_installer.dart`; `RsUpdateEvent.ready` thêm `sha256`; chưa chỗ nào trong
      app gọi - nối ở mục Modal, thư mục tải phải là `cacheDir/update`; chưa thử trên máy Android thật)
- [x] Modal trong app (2.2/2.7): tiến trình %, Huỷ, Thử lại, Tải thủ công; không mở trình duyệt ở luồng chuẩn (15/12/2026: `update_flow.dart`
      + `update_dialog.dart`, test `update_flow_test.dart`; trước khi cài hỏi khi đang gửi/nhận tệp, lưu tab để mở lại)
- [x] CLI `lotus-share-cli update` (ADR-0004 mục 2.7: cùng luồng 2.3 cho tệp CLI; Scoop in lệnh; bản rời đổi tên nguyên tử) (15/12/2026,
      `cli/src/self_update.rs`; cập nhật thật N-1 -> N chỉ thử được từ bản phát hành đầu có mô tả gói ký)
      (rà #164: FRB không huỷ future Rust khi Dart chỉ bỏ Stream ⇒ rời modal LUÔN `cancel()` token; mỗi lần Thử lại tạo token mới;
      `RsUpdater.fetch` báo `busy` khi lượt trước chưa xong; thư mục đệm phải tên `update`; rà #175: Android 10+ chặn im lặng màn xác nhận
      khi app ở nền ⇒ `installUpdateAndroid` treo tới khi Thử lại - modal luôn có Thử lại, kết quả `cancelled` của lượt cũ không hiện cho lượt mới)
- [ ] Modal - yêu cầu bổ sung từ bộ quy ước 13.95.2 (15/12/2026: HD-0203 + HD-0214 XONG trong PR modal - activity trung chuyển
      `UpdateStatusActivity` + `Relaunch.kt`, `update_gate.relaunch` khai, `device_check` chờ 👤 thử máy; HD-0211 Android XONG 15/12 nhánh `feat/cn2-ban-khong-chinh-thuc`:
      `UpdateInstaller.selfSignature` + `unofficial_dialog.dart`, test `test/widget/unofficial_dialog_test.dart`, modal khoá thêm Xuất dữ liệu (I6);
      còn HD-0148): HD-0203 (chỉ khoá vùng của app: không toàn màn, không luôn-trên-cùng, thu nhỏ/ẩn
      được, X/Back ẩn vào khay), HD-0214 (tự mở lại đúng một lần sau cập nhật, khai `update_gate.relaunch` cùng PR `silent_update: true`),
      HD-0211 (modal "Phiên bản không chính thức" Android so chứng thư APK + test, đổi `update_gate.unofficial_test` từ na sang tệp test;
      đọc bản kê chung tsumind.com), HD-0148 (nút gradient, kính mờ thanh đầu/menu/hộp thoại - token đã sinh trong `product_tokens.g.dart`)
      (16/12/2026: HD-0148 CHỜ phiếu XD-0073 ở `tsumind-ui-flutter` - mục 5.1 cấm app tự đặt gradient/bóng/độ mờ, `tsumind_ui` v0.17.0 chưa có widget
      và còn phụ thuộc `http`, trái ADR-0008; cần HD-0138 + PR #40 bên đó.
      Thứ tự theo phiếu điều phối XD-0074: bản MAJOR gỡ `http` trước, rồi bản MINOR có widget; chưa có ngày)
- [x] `app-integrity.json` (`install_scope: per-user`, `silent_update`), `docs/ARCHITECTURE.md` bảng 3 thư mục (15/12/2026: `silent_update: true`
      + `silent_test` + `relaunch` đã khai; 16/12/2026 bảng 3 thư mục xong, nhánh `fix/kn0061-chan-doan-mang-noi-dong`)
- [x] KN-0063 (16/12/2026, nhánh `fix/kn0063-commit-khi-resumed`): `UpdateInstaller` chỉ `commit` khi `MainActivity` RESUMED (ở nền ⇒ giữ
      phiên, `commit` ở `onResume`); phiên đã `commit` không có kết quả sau 60 giây app ở trước mặt ⇒ `abandon` + `UPDATE_CANCELLED` (modal
      cho bấm lại). 👤 thử máy: rời app khi đang tải ⇒ quay lại thấy màn xác nhận; bấm HOME ở màn xác nhận ⇒ sau 60 giây về modal (`device_check`)
      (rà #191 ĐẠT; còn biên: chia đôi màn hình/cửa sổ tự do - màn xác nhận ở cửa sổ khác không làm app `onPause` ⇒ 60 giây vẫn huỷ, bấm lại
      được; nếu gặp khi thử máy ⇒ chuyển sang `onTopResumedActivityChanged` API 29+)
- [x] HD-0220 (16/12/2026, nhánh `chore/sync-13.99-hd0220`: đồng bộ 13.99.1, cổng 26 -> 0; nút tải website qua `/tai/tep/`, `check-dist` chặn
      GitHub của hệ; còn manifest winget ở bản phát hành kế) (bộ quy ước 13.99.0, hạn bản phát hành kế, cổng TRƯỢT từ 01/03/2027): gỡ liên kết GitHub của hệ khỏi bề mặt người dùng thấy
      (16 dòng: website ban-quyen/tai-ve/bao-mat/huong-dan/noi-dung, `security.txt`, `fork_config.dart`; app bỏ nút Mã nguồn + `github.com`
      khỏi danh sách trắng mở ngoài app); lớp máy giữ + `GHLINK-MAY:`. Cần đồng bộ quy ước >= 13.99.0 trước. Ghi công bên thứ ba giữ nguyên
- [x] Huy hiệu bản cũ vàng/đỏ `update_gate.badge` (APP_INTEGRITY 2.6, cổng nhắc từ 13.98.0) TRƯỚC bản phát hành có CN2 (16/12/2026,
      nhánh `feat/cn2-huy-hieu-ban-cu`: `k` từ trường tuỳ chọn `ganDay` của `phien-ban.json` (= `recent`), `updateBadgeLevel` +
      `app/lib/util/native/update_badge.dart`: góc logo Cài đặt/Giới thiệu, Windows khay đã ghép + overlay thanh tác vụ, bản `-hc`; CLI in nhãn;
      tài sản `app/assets/badge/` từ `tools/gen_update_badge.sh`; `release-lotus.yml` chạy mọi test `update_gate` trước khi dựng APK).
      👤 thử máy Windows: thấy chấm than ở khay + thanh tác vụ khi chạy bản N-1
- [x] `network-egress.json` (NB1R, ADR-0004 mục 2.8) TRƯỚC bản phát hành có CN2 (16/12/2026, nhánh `feat/cn2-network-egress`: 19 -> 0 vi
      phạm, cổng 5f ĐẠT; gỡ máy chủ tín hiệu/STUN WebRTC mặc định, Android `allowBackup="false"` + bỏ `usesCleartextTraffic`, bảng ở
      `docs/ARCHITECTURE.md`, trang `/privacy/` thêm dòng tải cập nhật). NB1R phần CLI (tìm máy, gửi/nhận, kiểm bản mới) khi không có Internet XONG 16/12/2026
      (`tools/do_mang_ngoai.py`, CI job `rust`: mất Internet vẫn gửi/nhận, gói ra ngoài chỉ là DNS kiểm bản mới). Còn 👤 app Windows + Android: bật chế độ
      máy bay rồi bật lại Wi-Fi không có Internet, gửi/nhận hai chiều, và đo proxy một lượt
- [x] Đồng bộ quy ước 13.95.2 (15/12/2026, nhánh `chore/sync-quy-uoc-13.95`): LO-0033 (gọi `.standards/scripts/check-install-update.sh`,
      bỏ `scripts/cong-cai-dat.sh`), HD-0211 phần CI (`version_raise`, `kenh-phat-hanh.yml`, `--kiem-da-noi` ở job `prepare`), HD-0180
      (website/README gỡ macOS/iOS + cổng `check-nen-tang-dung.py`), HD-0158 (cổng `check-logo-nen.py`), HD-0148 (4 vai trò token mới)
- [x] (16/12/2026 đo lại `--kiem-da-noi` ĐẠT, XD-0067 đóng, biến repo `true`; winget LƯU Ý tới khi winget-pkgs#507314 gộp) Bản kê chung: chờ XD-0067 (phiên điều phối + tsumind: Environment `versions`, bí mật riêng, mục `lotus-share`); xong ⇒ biến repo
      `PHAT_HANH_SAN_SANG=true`, chạy tay `Kenh phat hanh` `version=26.11.1901`, `--kiem-da-noi` phải ĐẠT (hiện TRƯỢT đúng - chặn phát hành)
- [x] KN-0059 (15/12/2026, nhánh `feat/kn0059-aws-lc-rs`, ADR-0005; dựng thử mọi đích trước khi gộp): provider rustls kênh truyền tệp (`packages/core/src/http/`) sang `aws-lc-rs` + `prefer-post-quantum`, ADR repo; `update/` +
      `cli/src/update_check.rs` dùng chung - PR riêng, trước khi gộp Dependabot rustls >= 0.23.48
- [x] KN-0061 (16/12/2026, nhánh `fix/kn0061-chan-doan-mang-noi-dong`: phần sửa qua `-EncodedCommand`, `PSModulePath` chỉ của hệ thống, test CI
      `kiem-chan-doan-mang.ps1`): `support/scripts/chan-doan-mang.ps1` tự chạy lại chính tệp với `-Verb RunAs` từ thư mục cài theo người dùng (ghi được) ⇒
      chuyển phần sửa sang lệnh nội dòng hoặc chép vào thư mục chỉ quản trị ghi (`INSTALL_LOCATIONS.md` 1B điểm 5)
- [x] (16/12/2026, cùng nhánh KN-0061) `app/lib/util/native/cmd_helper.dart` (trang Khắc phục sự cố): `cmd.exe` nâng quyền bằng đường dẫn đầy đủ
      trong System32 + `/d` (không chạy AutoRun của HKCU). `powershell` chưa nâng quyền giữ tên trần: không thêm quyền cho kẻ tấn công
- [x] Nâng quyền (rà #194, 16/12/2026, nhánh `fix/cn2-inno-nang-quyen-ca-thu`): bộ cài Inno khoá `PSModulePath` + `netsh.exe` theo thư mục hệ thống ở đầu
      mọi khối lệnh nâng quyền; nút mở tường lửa gọi `System32\mmc.exe` thay `wf` (liên kết `.msc` trong HKCU)
- [x] HD-0101 TRƯỚC bản phát hành có CN2 (16/12/2026, nhánh `feat/hd0101-modal-ngoai-app`, ADR-0006): modal xác nhận + danh sách trắng cho mọi
      lối ra ngoài app (`link_policy.dart`, `open_external_dialog.dart`), modal "Ủng hộ tính năng mới" thay trang Ủng hộ, bỏ nút ở bản
      `TSU_KENH=play|appstore`; liên kết do thiết bị khác gửi: chỉ `https`, hỏi trước khi mở (trước đây mở mọi scheme). Pro: repo không có mã Pro
- [ ] Rủi ro còn lại, mức thấp, mới suy luận: `HKCU\Environment` (`COR_PROFILER_PATH`) có thể làm `powershell.exe` nâng quyền nạp DLL lạ - bộ cài và
      `chan-doan-mang.ps1` cần PowerShell (chờ trình gỡ, đổi loại mạng); muốn bỏ phải có tệp chạy nâng quyền riêng đã ký ở Program Files
- [x] (16/12/2026, nhánh `fix/cn2-inno-khoa-run-sau-go`: mã nguồn Inno xác nhận `DeleteUninstallDataFiles` chạy trước `usPostUninstall`; bộ cài chờ
      khoá Run mất hẳn tối đa 10 giây rồi mới ghi lại, trình gỡ từ bản này xoá khoá ở `usUninstall`) Bộ cài Inno `RunUninstaller` coi `unins000.exe`
      biến mất là gỡ xong; nếu khoá Run bị xoá SAU đó (`usPostUninstall`) thì mất khoá vừa ghi lại (rà #196)
- [ ] HD-0101 TRƯỚC bản phát hành có CN2: modal xác nhận + danh sách trắng cho mọi lối ra ngoài app, modal "Ủng hộ tính năng mới", bỏ nút ở bản
      `TSU_KENH=play|appstore`; liên kết do thiết bị khác gửi: chỉ `https`, hỏi trước khi mở (hiện mở mọi scheme)
- [ ] 👤 Thử máy KN-0061: tài khoản thường chạy "Chẩn đoán mạng" ⇒ đồng ý sửa ⇒ UAC ⇒ có quy tắc tường lửa; bấm Không ở UAC ⇒ báo chưa sửa gì.
      Thêm: gỡ cài đặt có giao diện ⇒ UAC ⇒ hết quy tắc tường lửa; nút mở tường lửa ở trang Khắc phục sự cố mở đúng bảng
- [x] Logo tab Nhận đứng yên (BRAND_ASSETS mục 8 cấm xoay dấu hiệu), chuyển động ở lớp ngoài `app/lib/widget/lotus_logo_halo.dart`: quầng
      sáng tĩnh, sóng lan, hai cung quỹ đạo màu thương hiệu; tắt khi ngoại tuyến/tắt Hiệu ứng/tab khác/giảm chuyển động (15/12/2026, chủ
      dự án yêu cầu; nhánh `feat/logo-co-dinh-hieu-ung`). 👤 Ảnh chụp thật trên Windows/Android ở đợt thử máy CN2
- [ ] 👤 HD-0158: ảnh gốc logo `support/brand/lotus-share/logo-source.png` chỉ 466×476 (bản 1024 đang phóng to) - cần ảnh >= 1024 px hoặc SVG
- [ ] Test 2.7 (a)-(f) + 👤 kiểm tay Windows thật (không UAC, không cửa sổ cài) và Android thật
      (16/12/2026 XONG các ca sau ở ca 8 + `GoNgam`, nhánh `fix/cn2-inno-nang-quyen-ca-thu`) (rà #171 lượt 2: thêm ca cho `kiem-bo-cai-windows.ps1` - thư mục cài có `'`/`’` qua `/DIR=`, khoá Run trỏ thư mục bản theo máy,
      lối tắt Gửi tới trỏ chỗ khác giữ nguyên; ca 3 chờ `unins000.exe` biến mất thay `Start-Sleep 3`)
- Trước khi nộp Google Play (nếu có): Play App Signing ký lại APK bằng khoá khác ⇒ modal "Phiên bản không chính thức" (HD-0211) sẽ chặn nhầm mọi
  người dùng Play. PHẢI đổi `selfSignature` (`UpdateInstaller.kt`) sang danh sách vân tay chấp nhận (thêm chứng thư ký ứng dụng của Play) cùng PR
  nộp Play; `acceptedVersionCode` (kênh APK) giữ một vân tay (rà #185)
- Cổng phát hành: bản có CN2 KHÔNG phát hành trước cổng phiên bản mục 2 (bản kê chung + modal khoá, SEC3/INT1) - ADR-0004 mục 3
- Sau CN2 (ADR-0004 mục 4): Phase Linux (AppImage `rename` nguyên tử, APT/RPM in lệnh) - ngoại lệ ADR-0009 làm Linux song song

## Phase LS1 - Nút Dán văn bản, khám phá thiết bị sau khi đổi mạng, kết nối QR (phiếu `20261126-LS1`, kèm `LG4`)

- [x] A. Nút Dán + Xoá + đếm ký tự trong hộp thoại gửi văn bản (đọc bộ nhớ tạm chỉ khi bấm; test widget)
- [x] B. Đổi mạng khi app đang mở: `NetworkChangeDetector` mọi nền tảng (kể cả Windows) => bind lại multicast, bỏ thiết
      bị mạng con cũ, quét lại; nút Làm mới cùng luồng; test Dart + Rust (bind lại 5 lần); nguyên nhân 10 trong
      `docs/vi/KHAM-PHA-THIET-BI.md`; `chan-doan-mang.sh/.ps1` kiểm nhóm multicast trên card hiện tại
- [x] LG4: gỡ "Có gì mới" tự bật (PRODUCT_POLICY 3.8); không có nhắc đăng nhập/Pro/Ủng hộ/đánh giá tự hiện; chưa dùng
      `tsudev_ui` nên chưa có `TsuAccountTile`/`removeLegacyLocalKeys` (làm khi nâng gói)
- [ ] C1. QR kết nối nhanh (`lotus://connect`, mã một lần 5 phút, ghim vân tay) - **thay đổi giao thức: 👤 chủ dự án
      duyệt thiết kế `docs/adr/0002-ls1-ket-noi-qr-cuc-bo.md` trước khi viết mã** (AGENTS.md B.3); PR riêng
- [ ] C2. QR điểm phát cục bộ (Android `startLocalOnlyHotspot`, Windows Mobile Hotspot) + ADR Wi-Fi Direct/BLE; PR riêng
- [ ] 👤 Thử thật đổi Wi-Fi (Windows + Android, cả hai chiều), ghi `logs/thu-thiet-bi/`

## Phase SEC3 - Rà soát bảo mật + làm sạch mã (phiếu `20261126-SEC3`, `20261201-MH1`, `20261125-INT1`)

- [ ] Theo phiếu; MH1 cần 👤 cài `age`/`minisign` trước (không bao giờ xoay khoá ký)

## Phase IOS1 - Hoàn thiện app iPhone bằng .ipa tự ký (ADR-0009, phiếu `HD-0289`)

- [x] CI `ios.yml` (xanh ở run 51992155227): dựng `.ipa` không ký; chạy thử trên iPhone 8 + iOS 16 và iPhone mới nhất; mọi tệp chạy trong gói nhận iOS 16
- [x] Chạy đúng khi không có quyền multicast: lỗi gửi chỉ ghi nhật ký, vẫn quét HTTP (`test_discovery_works_without_multicast`); máy thật thử ở mục 👤 dưới
- [x] (đạt trên cả hai máy 27/12, run 52023325514) Gửi/nhận hai chiều giữa app trên máy giả lập và `lotus-share-cli`, kiểm SHA-256; tự động trong CI
- [x] Phần mở rộng Chia sẻ viết lại (`ShareViewController.swift`): chép xong mới đóng, giữ tên tiếng Việt, thiếu nhóm ứng dụng thì báo lời nhắn, cùng phiên bản với app; CI không thử được, 👤 thử trên máy thật
- [x] Đang truyền (mọi lượt gửi và nhận) mà chuyển ứng dụng hoặc khoá màn hình thì xin thêm khoảng 30 giây chạy nền, chưa thử trên máy thật; thư viện Ảnh từ chối thì lưu vào Tệp
- [x] Đổi Wi-Fi và quay lại từ nền: rà mã 29/12, app kiểm lại cổng nhận, mở lại multicast, lấy lại IP mỗi lần quay lại; mạng đổi thì quét lại, cùng mạng thì không (có nút Làm mới)
- [x] Quyền Mạng cục bộ bị từ chối (`local_network_guard.dart`): dò bằng `NWBrowser`, bị chặn thì hướng dẫn mở Cài đặt; vừa được cho phép thì quét lại; thêm mục ở Khắc phục sự cố.
      Máy giả lập không chặn quyền này nên 👤 thử trên máy thật
- [x] Giao diện trên màn 4,7 inch của iPhone 8: không tràn, không che nút, cỡ chữ lớn, sáng và tối. Đã xem ảnh mọi màn 29/12 (run 52401879758); CI đỏ khi có màn tràn
- [x] Cách báo bản mới trên iOS, phía app (`HD-0289` đã trả lời 28/12, `.standards/docs/APP_INTEGRITY.md` mục 2.2.2), đọc kênh `appstore`: có `latest` mới hơn thì nhắc, đóng được, tối đa một lần mỗi ngày,
      nút Cập nhật mở App Store; bản đang chạy dưới `min` mới khoá; bản kê không có `min` thì chỉ nhắc. Test đủ ba ca. Máy chủ bản kê chưa hỗ trợ `min`, phải có trước lần phát hành iOS đầu
- [ ] 👤 Thử trên iPhone thật, gồm một máy iPhone 8 hoặc máy chạy iOS 16: cài, gửi/nhận với Windows và Android, sau 7 ngày cài lại còn dữ liệu; ghi `logs/thu-thiet-bi/`.
      Thử thêm: từ chối quyền Mạng cục bộ lúc mới mở (phải có hướng dẫn, bật lại trong Cài đặt rồi quay lại thì tự thấy máy), nút Chia sẻ, khoá màn hình khi đang truyền,
      để màn nhận xong còn mở rồi cho máy khác gửi tiếp (phải hỏi nhận bình thường)
- [x] Info.plist chỉ khai tiếng Việt
- [x] Rà `docs/store/app-store.md` và khai báo quyền riêng tư (29/12). Ảnh cửa hàng chụp ở IOS2, sau khi chốt bundle id

Nghiệm thu: CI xanh trên iPhone 8 giả lập và thử máy thật đạt. Không đăng `.ipa` lên website hay GitHub Release.

## Phase IOS2 - Apple Developer, TestFlight, App Store (sau IOS1)

- [ ] 👤 Đăng ký Apple Developer (99 USD/năm), xin quyền multicast ngay sau đó; theo `docs/vi/APPLE-IOS-MACOS.md` mục 4 (kiểm lại vì viết từ 11/2026)
- [ ] Rà chữ "Android" còn hiện trong app iPhone (Guideline 2.3.10): `whatsNew` v1_18_0
- [ ] Tạo ứng dụng ở App Store Connect rồi điền `appStoreId` ở `app/lib/util/link_policy.dart` TRƯỚC khi dựng bản nộp; còn trống thì nút Cập nhật mở trang Tải về. Job TestFlight phải chặn khi còn trống
- [ ] Khai kênh `appstore`, nền tảng `ios` trong `app-integrity.json` và bản kê; máy chủ bản kê phải nhận trường `min`
- [ ] Chốt bundle id trước lần nộp đầu (đổi được từ `com.tsudev.lotusshare` lúc này, sau đó thì không); 👤 chủ dự án xác nhận
- [ ] Khôi phục job ký + tải lên TestFlight trong `release-lotus.yml` từ commit `2d0b1012`, chỉ phần iOS; chạy thật các script `scripts/apple/`
- [ ] Thử TestFlight trên iPhone 8 và máy đời mới, có quyền multicast; nộp App Store; website hiện iPhone với nút App Store

## Phase WEB1 - Trang Tải về hiện trước bản đúng thiết bị (phiếu `HD-0290`)

- [x] Hàm nhận diện dùng chung cho trang chủ và `/tai-ve/` (`website/public/theme.js`), chạy trong trình duyệt, không gửi dữ liệu; xử lý iPad, Windows ARM, trình duyệt trong Zalo/Facebook
- [x] Màn đầu một nút chính kèm các bước cài; lệnh cài, danh sách gói, mã băm và kiểm chứng vào mục đóng sẵn; các liên kết neo cũ vẫn mở đúng chỗ
- [x] Không chắc thì cho chọn; luôn có lối đổi thiết bị; mã QR khi mở trên máy tính; tắt JavaScript vẫn đủ thẻ hệ điều hành
- [x] Kiểm tự động bằng 16 loại máy mẫu: máy có bản thì đúng một nút chính, máy chưa có bản hoặc không chắc thì chỉ có thẻ chọn (`check:thiet-bi`, chạy trong job Website); đạt CSP, WCAG, kiểm dist

Nghiệm thu: người dùng Windows, Android, Linux, iPhone mở trang đều thấy đúng một nút chính (iPhone: lời nhắn chưa có bản cho tới khi IOS2 xong).
