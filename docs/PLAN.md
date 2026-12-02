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
> (bỏ qua có ghi chú vì chưa có secret). Còn 👤: tạo token tầng 1 `cloudflare-tsumind-workers.env` + secret tầng 0, rồi thu hồi
> `lotus-share-cloudflare.env` (xem `logs/STATE.md`).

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
- [ ] 👤 Thu hồi token cũ `lotus-share-deploy` + xoá `~/.config/tsumind/lotus-share-cloudflare.env`

## Phase TM7b - Định danh cài đặt và kênh gói (B8, B10, phiếu `20261201-DL1`)

Điều kiện: Phase TMD1 xong (kênh cập nhật trên `*.tsumind.com`).

- [ ] Quyết định theo DL1: Windows `CompanyName` (thư mục `%APPDATA%\TsuDEV\Lotus Share`) - đổi kèm bước chép lần chạy đầu
      (mẫu qulythuchi `legacy_dir_native.dart` + test) hoặc giữ vĩnh viễn; Linux `APPLICATION_ID`, macOS bundle: khuyến nghị GIỮ
      (libsecret/sandbox không đọc được chỗ cũ); Android `applicationId` = app mới - 👤 chủ dự án quyết
- [ ] Bước chuyển dữ liệu có test; khoá ký/updater/keystore không đổi (`git diff` rỗng)
- [ ] B10: winget `tsumind.LotusShare`, bucket Scoop `tsumind`, APT/RPM theo cầu nối `PACKAGING.md`; bản cầu nối kênh cũ
- [ ] 👤 Cửa hàng: listing mới nếu đổi `applicationId` (không tự gỡ listing cũ)
- [ ] Gỡ mẫu nhóm 4-5 khỏi `allowlist-legacy.txt`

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
