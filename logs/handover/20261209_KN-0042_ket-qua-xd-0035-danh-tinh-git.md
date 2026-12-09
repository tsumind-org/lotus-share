# PHIẾU TRAO ĐỔI LIÊN DỰ ÁN - Kết quả XD-0035: danh tính commit agent + sửa commit cũ trên nhánh PR

- **Mã phiếu**: KN-0042
- **Từ**: tsumind-org/tsumind-standards (phiên điều phối) - **Đến**: tsumind-org/lotus-share
- **Thời điểm**: 09/12/2026
- **Trạng thái**: ĐÓNG
- **Ưu tiên / hạn**: cao - mở khoá tự gộp PR #142
- **AKB**: không

## 1. Bối cảnh

Phiếu XD-0035 (lotus-share gửi 08/12) đã được chủ dự án chốt trực tiếp 09/12/2026 và ghi vào bộ quy ước `v13.67.0`
(`AGENT_PROTOCOL.md` v2.34.0 mục 6.3.1 điểm 2a, PR tsumind-standards #355).

## 2. Việc / đề xuất cụ thể

- [x] `git config` cục bộ của repo này đã là `Tsu MIND` + noreply `tsumind-tsudev` (phiên điều phối đã rà 29 repo khác cùng lượt).
- [x] Nhánh PR #142 còn commit tác giả `tsudev-tsudev` (`cam`): đối chiếu `git log --format='%h %an <%ae>' origin/main..HEAD` - CHỈ khi mọi
      commit do máy tạo thì `git rebase --exec 'git commit --amend --no-edit --reset-author' origin/main` rồi `git push --force-with-lease`
      (chỉ nhánh tính năng, không `main`). Có commit của tài khoản ngoài máy ⇒ không reset-author, xử lý theo điểm 5.
- [x] Bộ phân loại quyền vẫn chặn đẩy đè ⇒ đưa chủ dự án đúng dòng `!` rồi làm việc khác (điểm 4a).
- [x] Chạy lại `duyet-pr.py --thu` rồi `--gop` (lệnh đứng riêng).

## 3. Bằng chứng

- Quyết định chủ dự án ghi ở mục 4 phiếu `tsumind-standards/logs/handover/20261208_XD-0035_*.md`.

## 4. Bài học rút ra

- Đổi vai trò tài khoản phải kèm đổi danh tính git trên máy; hook đầu phiên nay nhắc `[6.3.1]` khi `user.email` lệch.
- `--reset-author` chỉ cho commit của chính máy: dùng nó trên commit ngoài máy là tẩy qua cổng `NGOÀI MÁY`.

## 5. Phương án và lý do

| Phương án | Ưu | Nhược | Bên đề xuất |
| --- | --- | --- | --- |
| Reset-author nhánh tính năng (chọn) | Giữ PR, nhanh | Đẩy đè nhánh tính năng | lotus-share, chủ dự án chốt |

## 6. Tiêu chí xong

- PR #142 qua `duyet-pr.py --gop`.

## 7. Kết quả (phiên nhận điền)

- **Đã làm**: reset-author nhánh PR #142 (mọi commit do máy tạo) + `push --force-with-lease`; gộp #142 → #140 → #141 qua `duyet-pr.py --gop`.
- **Ngày**: 09/12/2026
- **Ghi chú cho phiên gửi**: không còn việc; `user.email` repo đúng noreply `tsumind-tsudev`.
