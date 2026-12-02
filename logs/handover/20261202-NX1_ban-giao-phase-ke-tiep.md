# PHIẾU BÀN GIAO 20261202-NX1 - Các task/phase kế tiếp của repo `lotus-share`

- **Từ:** phiên `lotus-share-ce` (agent-lotus, Phase TMD1 - đã XONG 02/12/2026) - **Đến:** phiên `lotus-share-d8` (agent-lotus, LS1)
- **Theo yêu cầu:** chủ dự án, 02/12/2026
- **Trạng thái:** MỞ

## 0. QUY TẮC DỪNG (chủ dự án yêu cầu - tiết kiệm token/limit)

1. Làm XONG task/phase **hiện tại** của phiên (LS1 phần đang dở) theo tiêu chí trong `docs/PLAN.md`: build/test/cổng xanh, PR tự
   merge theo ADR-0002, `[x]` PLAN, cập nhật `logs/STATE.md`, AKB (`akb close` + `akb sync --project lotus-share`).
2. Sau đó **DỪNG**, KHÔNG tự bắt đầu phase kế trong cùng ngữ cảnh. Báo đúng một dòng:
   `✅ <Phase/task> xong. Gõ /clear rồi "tiếp" để sang <phase kế theo mục 2 dưới đây>.`
3. Mỗi ngữ cảnh mới sau `/clear` chỉ làm MỘT phase của mục 2, xong lại dừng như bước 2.

## 1. Bối cảnh đã xong (đừng làm lại)

- **TMD1 XONG**: `lotus.tsumind.com` chạy song song `lotus.tsudev.com` (PR #130 #131 #133 #134; phiếu `20261201-TMD1` ĐÓNG).
  Nguồn tên miền duy nhất `ten-mien.json`; deploy website: `scripts/deploy-website.sh --kiem` rồi `scripts/deploy-website.sh`
  (token dự án `~/.config/tsumind/lotus-share-cloudflare.env`, hạn ~02/03/2027, tạo lại bằng `scripts/nhap-token-cloudflare.sh`).
- Check bắt buộc đã đổi tên trong ruleset: `Quy ước`, `Website`. `Website` có tự thử lại khi API winget-pkgs trả 429 (#133).
- Bài học (AKB `LES-20261202-0126-77b6`): nhiều phiên cùng repo => làm trong worktree riêng `~/projects/.wt-<việc>/lotus-share`,
  không `git switch` trong thư mục chung; `check-naming.sh` chỉ in 50 dòng đầu.

## 2. Hàng đợi phase kế tiếp (làm từ trên xuống, mỗi phase một ngữ cảnh)

| # | Phase / task | Nguồn | Điều kiện / lưu ý |
| --- | --- | --- | --- |
| 1 | **TK1-ADR3** - xếp tầng token theo ADR-0003, đồng bộ `.standards/` | `logs/handover/20261202-TK1-ADR3_*.md` | Chạm `scripts/deploy-website.sh` + `scripts/nhap-token-cloudflare.sh` (viết ở TMD1, đang đọc token tầng 2 `lotus-share-cloudflare.env` - repo có custom domain trên 2 zone, xét lý do giữ tầng 2 hay sang tầng 1). `MUST NOT` dùng `cloudflare.env` để deploy. Agent không tự tạo/xoay token; thiếu quyền ⇒ 👤 vào STATE. |
| 2 | **TM7b** - định danh cài đặt + kênh gói (B8, B10) | `docs/PLAN.md` Phase TM7b, phiếu `20261201-DL1` | Điều kiện TMD1 đã đạt. Mặc định an toàn của DL1: GIỮ Linux `APPLICATION_ID`, macOS bundle; Windows `CompanyName` đổi chỉ kèm bước chép dữ liệu lần chạy đầu có test (hoặc giữ + `TMNC-EXCEPTION`); Android `applicationId` = 👤 chủ dự án quyết. Khoá ký/updater/keystore KHÔNG đổi. |
| 3 | **LS1 phần C** (C1 QR kết nối nhanh, C2 điểm phát cục bộ) | `docs/PLAN.md` Phase LS1, phiếu `20261126-LS1` | CHẶN tới khi 👤 duyệt `docs/adr/0002-ls1-ket-noi-qr-cuc-bo.md`. Chưa duyệt ⇒ bỏ qua, làm phase 4. |
| 4 | **SEC3** - rà soát bảo mật + làm sạch mã | `docs/PLAN.md` Phase SEC3, phiếu `20261126-SEC3`, `20261201-MH1`, `20261125-INT1` | MH1 cần 👤 cài `age`/`minisign` trước. Không bao giờ xoay khoá ký. Bảo mật ⇒ lên Opus (Plan Mode) theo quy tắc máy. |

Việc 👤 song song (không phải phase, chỉ nhắc chủ dự án khi báo cáo): duyệt ADR-0002 LS1; thử thật đổi Wi-Fi (LS1-B); thử thật
trước phát hành kế tiếp (khay Windows, Android...) - xem `logs/STATE.md`.

## 3. Kết quả (phiên nhận điền)

- 02/12 `lotus-share-aa`: hàng 1 TK1-ADR3 XONG phần agent (Phase TK1 trong `docs/PLAN.md`). Kế: hàng 2 TM7b.
