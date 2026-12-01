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

> **Tiến độ 02/12 (WIP, nhánh `feat/tmd1-lotus-tsumind-com`, worktree `~/projects/.wt-tmd1/lotus-share` - KHÔNG làm trong
> thư mục chung, phiên LS1 đang dùng):** đã viết xong mã (nguồn tên miền duy nhất `ten-mien.json`; website/app/CLI đọc
> hoặc test đối chiếu; app/CLI đọc `phien-ban.json` host mới rồi dự phòng host cũ; `wrangler.jsonc` khai 2 host + ghim
> `account_id`; `scripts/deploy-website.sh --kiem`; đổi `tsudev.com` -> `tsumind.com` toàn repo trừ `pkg.tsudev.com`;
> allowlist nhóm 3 thu hẹp; `check-naming` full strict OK, `check-standards` đạt, website build + check-dist 0 lỗi (trước
> khi dời worktree)). **CÒN:** chạy lại trong worktree `flutter analyze` + test `test/unit/config` +
> `update_check_test.dart`, `cargo test` (cli) + `cargo fmt --check` (chỉ sửa tệp mình chạm),
> `npm ci && npm run build` (429 winget-pkgs: build KHÔNG kèm GITHUB_TOKEN); ảnh `website/public/og-image.png` còn chữ host
> cũ - chạy `website/scripts/brand_assets.py --fonts <dir BeVietnamPro>`; thêm câu dự phòng host cũ vào
> `docs/vi/CAP-NHAT-BAT-BUOC.md`; PR + tự merge khi xanh; 👤 token; PR riêng đổi tên 2 check + phiếu điều phối; điền
> mục 5 phiếu TMD1 + nhắn phiên tsudev-standards danh sách miễn 301.

- [ ] 👤/token: tệp `~/.config/tsumind/lotus-share-cloudflare.env` (`CLOUDFLARE_API_TOKEN` + `CLOUDFLARE_ACCOUNT_ID`, quyền
      `Workers Scripts:Edit` tài khoản + `Workers Routes:Edit` + `DNS:Edit` trên zone `tsudev.com` VÀ `tsumind.com`) - chưa có
- [x] `scripts/deploy-website.sh` nạp token dự án, `--kiem` chỉ-đọc (whoami, account_id ghim) trước khi ghi
- [x] `website/wrangler.jsonc` `routes`: khai ĐỦ `lotus.tsudev.com` + `lotus.tsumind.com` trong cùng lần deploy (deploy đồng bộ đè)
- [ ] Kiểm `~/projects/tsumind-infra/scripts/check-hosts.sh lotus`: mã giống host cũ, chứng chỉ, 4 header
- [ ] B9: gom URL site về một chỗ (`noi-dung.ts`/`astro.config.mjs`/`fork_config.dart`/`update_check.dart`/CLI), bật canonical,
      og:url, sitemap, robots, og-image sang `lotus.tsumind.com`; app/CLI đọc `phien-ban.json` host mới, dự phòng host cũ
- [ ] Danh sách miễn trừ 301 gửi phiên điều phối: `/phien-ban.json`, `/tai/*`, `/tai-ve/`, `/.well-known/security.txt`
- [ ] Đổi tên check bắt buộc `Website lotus.tsudev.com (build + kiểm tra)` theo `TSUMIND_MIGRATION.md` 0.6.3 (PR riêng +
      phiếu cho phiên điều phối sửa ruleset), gộp cùng `Cổng kiểm quy ước tsudev` → tên trung tính (`Quy ước`)
- [ ] Gỡ mẫu nhóm 3 khỏi `allowlist-legacy.txt` (trừ dòng song song có `TMNC-EXCEPTION`)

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

- [ ] Theo phiếu `logs/handover/20261126-LS1_*.md` (nghiệm thu ghi trong phiếu)

## Phase SEC3 - Rà soát bảo mật + làm sạch mã (phiếu `20261126-SEC3`, `20261201-MH1`, `20261125-INT1`)

- [ ] Theo phiếu; MH1 cần 👤 cài `age`/`minisign` trước (không bao giờ xoay khoá ký)
