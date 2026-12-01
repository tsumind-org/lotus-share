# PHIẾU BÀN GIAO - D-19: tài khoản giữ tên `tsudev-tsudev`, gỡ phụ thuộc tên người trên GitHub

- **Mã phiếu**: 20261201-ACC1R
- **Từ**: phiên điều phối `tsumind-standards` (projects-40) - **Đến**: phiên repo `lotus-share`
- **Thời điểm**: 01/12/2026
- **Trạng thái**: MỞ
- **Nguồn**: bộ quy ước `v10.8.0` - `TSUMIND_MIGRATION.md` mục 0.6.2 (D-19), `GIT_WORKFLOW.md` mục 7; phiếu gốc ACC1 ở repo standards

## 1. Bối cảnh (đo 30/11-01/12/2026)

- Tài khoản làm việc của chủ dự án (id `291851597`) nay tên **`tsumind-tsudev`**. Tên **`tsudev-tsudev`** nay là **tài khoản giữ tên**
  khác (id `245447864`, trước là `b4djl1h`): `@tsudev-tsudev` / `github.com/tsudev-tsudev` KHÔNG còn là chủ dự án.
- Chuyển hướng `github.com/tsudev-tsudev/<repo cũ>` vẫn 301 - chỉ chết nếu có repo CÙNG TÊN dưới `tsudev-tsudev`.
  `MUST NOT` tạo/fork/đổi tên repo nào thành tên cũ ở đó.
- Nhãn `gh` trên máy lệch: `gh auth token --user tsudev-tsudev` = tài khoản `tsumind-tsudev`. Kiểm tên thật bằng `gh api user -q .login`.
- Nguyên tắc mới: `CODEOWNERS`, ruleset bypass, URL updater/manifest/tài liệu tải về chỉ dùng team/org
  (`@tsumind-org/chu-so-huu`, `github.com/tsumind-org/<repo>`), không tên người. Cổng `check-standards.sh` mục 5c cảnh báo
  (cần `sync-standards.sh --ref v10.8.0` sau khi bản này phát hành).
- Đo lại: `~/projects/tsudev-standards/tsudev-standards/scripts/b11/gh-url-audit.sh --owner tsudev-tsudev --chi-tiet`.

## 2. Việc của repo này
- [ ] PR #119 (`CODEOWNERS` → `@tsumind-org/chu-so-huu`) chờ chủ dự án duyệt; sau merge gỡ worktree
      `~/projects/.wt-b11/co-lotus-share` (`git -C ~/projects/lotus-share worktree remove ~/projects/.wt-b11/co-lotus-share`).
- [ ] `CODE_SIGNING.md` dòng 25-26, 51-52: vai trò committer/reviewer/approver ghi `@tsudev-tsudev` = tài khoản giữ tên, SAI người.
      Đổi sang `@tsumind-tsudev` (tài khoản thật của chủ dự án) hoặc team `@tsumind-org/chu-so-huu`; nếu chính sách ký (SignPath) bắt
      buộc tên người thì dùng `tsumind-tsudev`.

## 3. Ràng buộc

- Lịch sử (nhật ký phiên, ADR, CHANGELOG, `.handoff/` cũ) GIỮ NGUYÊN - không viết lại quá khứ.
- `CODEOWNERS`, `NOTICE`, `LICENSE`, dòng bản quyền bị cổng "Bảo vệ bản quyền" chặn ⇒ PR riêng, chờ chủ dự án duyệt; KHÔNG Approve
  bằng tài khoản `nguyentrangtinhsu`, không lách cổng.
- Updater: đổi tiền tố tin cậy chỉ khi manifest ký mới đã phát hành ở URL mới; giữ test âm. KHÔNG xoay khoá ký.
- Không in token; `GH_TOKEN=$(gh auth token --user tsudev-tsudev) <lệnh>` (nhãn này = tài khoản `tsumind-tsudev`).
- Xong: cập nhật STATE của repo, đánh dấu phiếu XONG, nhắn phiên điều phối `projects-40` (hoặc ghi STATE để phiên sau đọc).

## 4. Kết quả (phiên repo)

- 01/12/2026: `CODE_SIGNING.md` vai trò → `@tsumind-tsudev`; `AGENTS.md` người liên hệ → team `@tsumind-org/chu-so-huu`; bộ lọc
  GitHub Sponsors của trang Ủng hộ chỉ nhận `tsumind-tsudev` (trước nhận mọi `sponsors/tsudev*`, gồm tài khoản giữ tên). PR #119 vẫn chờ chủ dự án.
