# Phiếu MH1 - Mã hoá dữ liệu bí mật lúc lưu trữ (lotus-share)

- **Từ**: phiên điều phối tsumind-standards, 01/12/2026 (chủ dự án ủy quyền phát phiếu)
- **Phiếu gốc**: `~/projects/tsudev-standards/tsudev-standards/logs/handover/20261201-MH1_ma-hoa-du-lieu-bi-mat-luc-luu-tru-toan-he.md` (nhóm A-D, quy trình 6 bước, điều cấm). Mẫu đã làm: tsufiles PR #165 / XK1.
- **Nhóm áp dụng**: A, B

## 1. Tài sản phát hiện (khảo sát CHỈ siêu dữ liệu 01/12/2026)

- A: `~/.config/lotus-share/keys/android-release.jks` + `key.properties` cùng thư mục.
- B: `~/.config/lotus-share-cli/identity.pem` (PEM bản rõ).
- Symlink `~/.config/tsudev-lotus` trỏ tới đường dẫn hỏng - dọn.

## 2. Việc cần làm

1. Kiểm kê lại bằng `python3 ~/.claude/hooks/noleak-inspect.py <tệp>` (bản đã sửa #135) - KHÔNG đọc nội dung tệp bí mật.
2. Khoá ký phát hành (nhóm A): mã hoá lại bằng `age` với CÙNG khoá - **KHÔNG BAO GIỜ xoay khoá ký/updater**. Ký thử một tệp mẫu
   và kiểm chữ ký bằng khoá công khai TRƯỚC khi `shred -u` bản rõ. Mật khẩu không nằm cùng thư mục với khoá.
3. Tệp `.env`/token (nhóm B): đúng `KEY=VALUE`, quyền 600, thư mục 700, chỉ trên ổ Linux.
4. Sao lưu (nhóm C): chỉ `.age`; bản rõ đã có `.age` tương ứng (kiểm giải mã được) thì `shred -u`.
5. Dữ liệu người dùng (nhóm D): quyền 600, không bản rõ ngoài máy.
6. Cần `age`/`minisign`: máy chưa cài - chủ dự án chạy `sudo apt install age minisign` (đã ghi STATE điều phối).

## 3. Tiêu chí xong

- Không còn khoá/bí mật bản rõ ngoài chuẩn 12.2; mọi tệp RAW_TOKEN đã KEY=VALUE; ký thử đạt; ghi kết quả + ngày giờ vào mục 4.
- Phát hiện nguy cơ lộ mới: phiếu XK theo `.standards/docs/templates/XOAY_KHOA.md`, báo chủ dự án.

## 4. Kết quả (agent repo điền)

- 02/12/2026 (phiên điều phối):
  - A: mật khẩu keystore chuyển từ `~/.config/lotus-share/keys/key.properties` (cùng thư mục với `.jks`) sang
    `~/.config/tsumind/lotus-share-android.env` (KEY=VALUE, 600). CÙNG khoá: SHA-256 chứng thư trước/sau `ad1be603…be1f45` khớp
    `docs/vi/PHAT-HANH.md`; ký thử jar + `jarsigner -verify` đạt. `key.properties` đã `shred -u`; thư mục khoá chỉ còn `android-release.jks` (600/700).
    Script `tools/day-khoa-ky-android.sh` đọc tệp mới, kiểm vân tay trước khi đẩy, mật khẩu qua stdin thay argv: **PR #139** (chờ chủ dự án duyệt - script ký).
  - B: `~/.config/lotus-share-cli/identity.pem` là khoá TLS định danh thiết bị, CLI đọc lúc chạy (không phải khoá ký phát hành);
    600, thư mục 700, ổ Linux - đạt 12.2. Mã hoá lúc lưu cần CLI hỗ trợ passphrase/keyring - ghi thành việc riêng nếu chủ dự án muốn.
  - Symlink `~/.config/tsudev-lotus` KHÔNG hỏng: `/home/devtsuitstmy` → `/home/tsumind`, nên vẫn trỏ đúng `~/.config/lotus-share`. Giữ nguyên.
  - 👤 Chủ dự án: sao lưu keystore và mật khẩu ở HAI nơi (mật khẩu vào trình quản lý mật khẩu); duyệt PR #139.
- **Trạng thái: XONG phần agent** (còn PR #139 chờ duyệt).
