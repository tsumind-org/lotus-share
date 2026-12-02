# PHIẾU BÀN GIAO - TK1: chuyển token nền tảng theo ADR-0003 (tài khoản × nhóm quyền) + deploy production qua CI

- **Mã phiếu**: 20261202-TK1-ADR3 (kèm HT1)
- **Từ**: phiên điều phối (theo ADR-0003 tsumind-standards, đã chấp nhận 02/12/2026, bộ quy ước v10.11.0) - **Đến**: phiên repo `lotus-share`
- **Thời điểm**: 02/12/2026
- **Trạng thái**: XONG 02/12/2026 (còn 👤 thu hồi token cũ `lotus-share-deploy`)
- **Nhánh git**: `chore/tk1-token-tang`

## 1. Bối cảnh

ADR-0003 (`.standards/docs/adr/0003-pham-vi-token-theo-tai-khoan-nhom-quyen.md`, `SECURITY_BASELINE.md` 12.6) thay quy tắc 30/11/2026
"mỗi dự án một token": Cloudflare Pages/Workers/D1, Vercel, Render chỉ cấp quyền theo cả account ⇒ token riêng dự án không cô lập được
gì mà nhân số token phải xoay. Bốn tầng: 0 CI production; 1 máy agent `~/.config/tsumind/<nen-tang>-<tai-khoan>-<nhom-quyen>.env`;
2 riêng dự án chỉ khi cô lập được thật/khách/dữ liệu cá nhân; 3 chỉ đọc.
Repo này đang dùng: Cloudflare (kiểm kê `tsumind-standards/logs/TK1_TOKEN_INVENTORY.md`).

## 2. Việc cần làm

- [ ] Đồng bộ `.standards/` lên bản có ADR-0003.
- [ ] Liệt kê mọi chỗ đọc token nền tảng (script deploy, `package.json`, workflow, tài liệu) - grep TÊN tệp/biến, không đọc giá trị.
- [ ] Xếp tầng từng token (ghi lý do vào `AGENTS.md` mục B.1 "Token nền tảng"): Tầng 1; đích tầng 0.
      Token chỉ Pages/Workers/D1 ⇒ tầng 1 (`cloudflare-tsumind-pages.env`, hoặc nhóm `workers` khi chủ dự án tạo).
      Giữ tầng 2 chỉ khi: R2 bucket/zone/repo/domain riêng, dự án khách, hoặc dữ liệu cá nhân production chưa lên tầng 0.
- [ ] `MUST NOT` dùng `~/.config/tsumind/cloudflare.env` (token hạ tầng của `tsumind-infra`) để deploy.
- [ ] Script deploy: đọc tầng 2 (nếu có lý do) → tầng 1; ghim `account_id`/`project_ref` trong repo; `--kiem` chỉ đọc trước khi ghi,
      báo lỗi khi tài khoản của token khác giá trị ghim; không `wrangler login` chung; không in giá trị token.
- [ ] Đích tầng 0: workflow deploy production trong GitHub Actions khi merge `main` (`environment: production` chỉ nhánh `main`,
      Environment secret của repo này - không org secret, action ghim SHA, OIDC khi nền tảng hỗ trợ; dữ liệu cá nhân production ⇒
      required reviewer là chủ dự án). Token CI là token KHÁC token máy agent - 👤 chủ dự án tạo và nhập vào Environment secret.
- [ ] **HT1 - sổ hạn** (`SECURITY_BASELINE.md` 12.6 điểm 4): mỗi token repo dùng (sau khi xếp tầng) phải có dòng trong sổ máy
      `~/.local/share/tsumind/so-han.tsv` - kiểm `python3 ~/.claude/hooks/so-han.py kiem --ngay 400`; thiếu thì báo phiên điều phối TÊN
      tệp + biến + hạn + tên hiển thị trên dashboard (không giá trị) để ghi sổ. Token hết hạn chưa thay ⇒ không gia hạn sớm hơn ngày nhắc.
- [ ] Thiếu token tầng cần ⇒ ghi việc 👤 vào `logs/STATE.md` kèm đúng tầng + nhóm quyền + hạn, làm việc khác tiếp. Agent KHÔNG tự
      tạo/xoay token.

## 3. Tiêu chí xong

- Không còn chỗ nào trong repo đọc token ngoài tầng đã xếp; `--kiem` chạy đạt với token mới; một lần deploy thật (hoặc deploy CI)
  thành công và kiểm chứng trang/dịch vụ chạy.
- `AGENTS.md` B.1 ghi tầng token + nơi ghim `account_id`.
- Báo phiên điều phối: token cũ nào đã hết chỗ dùng (tên tệp, không giá trị) để chủ dự án thu hồi.

## 4. Cảnh báo

- Repo này cũng là `tsudev-lotus` (thư mục `~/projects/tsudev-lotus` là liên kết tới đây): khoá APK/keystore ngoài phạm vi.

- **KHÔNG thu hồi token cũ trước khi chuyển xong + kiểm chứng** (không gián đoạn dịch vụ); việc thu hồi do chủ dự án làm.
- Khoá ký phát hành (updater, keystore, code signing, GPG kho gói) ngoài phạm vi: không gộp, không xoay.
- Kiểm token chỉ bằng `python3 ~/.claude/hooks/noleak-inspect.py <tệp>` (Zero Secret Exposure 12.1).

## 5. Kết quả (phiên `lotus-share-aa`, 02/12/2026)

- `.standards/` v10.11.0. Kiểm kê: chỉ `scripts/deploy-website.sh` + `scripts/nhap-token-cloudflare.sh` đọc token (Cloudflare);
  workflow chưa có chỗ nào.
- Xếp tầng (`AGENTS.md` B.1): tầng 0 `website-deploy.yml` + environment `production` (đã tạo, chỉ `main`, chưa có secret => job bỏ
  qua có ghi chú); tầng 1 `cloudflare-tsumind-workers.env` (MỚI - đo 02/12: `cloudflare-tsumind-pages.env` trả `workers/domains`
  lỗi 10000, không thấy zone => không đủ cho Worker + custom domain); tầng 2 KHÔNG có lý do.
- Script đọc tầng 0 → tầng 1 → tệp CHUYỂN TIẾP `lotus-share-cloudflare.env` (cảnh báo). `--kiem` ĐẠT (đang chạy bằng tệp chuyển tiếp).
- Token đã hết chỗ dùng sau khi có tầng 1: `lotus-share-cloudflare.env` (dashboard "lotus-share-deploy") - chủ dự án thu hồi SAU
  khi tầng 1 deploy kiểm chứng. HT1: tệp này THIẾU dòng trong sổ hạn (hạn ~2027-03-02) - đã báo phiên điều phối.
- Gợi ý toàn hệ: nhóm `workers` (tầng 1) dùng chung được cho mọi repo deploy Worker có custom domain trên `tsumind.com`.
- 02/12 (sau): chủ dự án tạo tầng 1 + secret tầng 0; `--kiem` báo tầng 1; run CI 46808837609 deploy ĐẠT (Version `cb5dbc0a`).
