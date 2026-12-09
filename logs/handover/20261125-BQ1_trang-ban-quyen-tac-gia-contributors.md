# PHIẾU BQ1 - Trang "Bản quyền": tác giả, đồng tác giả, contributors, các phiên bản

- **Mã phiếu**: 20261125-BQ1 - **Từ**: phiên `tsudev-7d` (repo tsudev), 25/11/2026 - **Trạng thái**: ĐÓNG (10/12/2026)
- **Phiếu gốc**: `~/projects/tsudev/logs/handover/20261125-ECO1_nhan-open-private-ho-so-ung-ho-go-pro.md` (mục 1.2, 5)
- **Yêu cầu chủ dự án (25/11/2026)**: minh bạch quyền tác giả - người dùng phân biệt được sản phẩm do cá nhân/cộng đồng
  xây; đáp ứng điều khoản giấy phép và pháp luật về quyền tác giả.

## Việc

1. **trang Bản quyền của Lotus Share** hiện ĐẦY ĐỦ:
   - Tác giả: TsuDEV (Nguyễn Trang Tình Sử) - repo `tsudev-org/lotus-share`.
   - Đồng tác giả: repo gốc (nếu là fork - xem NOTICE/README).
   - Contributors: danh sách tài khoản GitHub có đóng góp ở repo gốc VÀ repo `tsudev-org/lotus-share` (ảnh đại diện, tên, liên kết hồ
     sơ, số commit), lọc bot (`[bot]`, dependabot, github-actions).
   - Các phiên bản: danh sách Release (tag, ngày DD/MM/YYYY, liên kết ghi chú phát hành), đánh dấu bản mới nhất.
2. **Nguồn số liệu (0 đồng, không gọi GitHub lúc người dùng mở trang)**: script gọi GitHub REST
   `GET /repos/{owner}/{repo}/contributors` + `/releases` (trong CI dùng `GITHUB_TOKEN`), ghi JSON vào repo; Action
   hằng tuần mở PR khi đổi (ghim SHA action, quyền tối thiểu). Không có web thì nhúng vào màn hình "Giới thiệu/Bản
   quyền" của app.
3. Giữ nguyên NOTICE/LICENSE và ghi công tác giả gốc theo giấy phép; trang chỉ BỔ SUNG, không thay NOTICE.
4. Định dạng dòng ngắn dùng chung toàn hệ (tsudev.com hiện trên thẻ app): `Author: TsuDEV + N Contributors` - N là số
   contributor KHÁC chủ dự án (đếm cả repo gốc).
5. Giao diện theo `.standards` (Sáng · Tối · Hệ thống, tương phản AA), không ghi "do AI".

## Kết quả xử lý

- 25/11/2026 - tsudev-7d: mở phiếu.
- 10/12/2026 - lotus-share (Claude): chủ dự án CHỐT hướng "Đủ theo BQ1" (thay quyết định 12/11/2026 ở AGENTS.md B.4/B.5 về phần
  ghi công): trang Bản quyền website ghi tác giả TsuMIND; đồng tác giả = repo gốc (tên + liên kết như NOTICE); contributors của CẢ repo
  gốc lẫn `tsumind-org/lotus-share` (lọc bot); danh sách phiên bản. Khi làm: sửa AGENTS.md B.4 dòng "Không ghi Dựa trên LocalSend" +
  B.5 "Không thêm ghi công ở chỗ khác" cho khớp; NOTICE/LICENSE giữ nguyên. Chưa viết mã (phiên sau, sau CN2 bước Inno hoặc xen trước).
- 10/12/2026 - lotus-share (Claude): LÀM XONG trên nhánh `feat/bq1-ban-quyen`. Mục 1: `/ban-quyen/` có Tác giả TsuMIND (328 commit
  riêng), Đồng tác giả Tienisto (Tien Nam Do, `localsend/localsend`), người đóng góp 2 nhóm (ảnh tự host, tên, hồ sơ, số commit; lọc bot +
  tài khoản tự động + tài khoản chủ dự án), 7 phiên bản (DD/MM/YYYY, nhãn Mới nhất). Repo lotus-share mang cả lịch sử gốc ⇒ nhóm Lotus
  Share chỉ đếm commit vượt phần thừa hưởng (hiện 0 người ngoài chủ dự án). Mục 2: `website/scripts/ban-quyen-github.mjs` (+ `--check`),
  `website/src/lib/ban-quyen.ts` kiểm lúc build, workflow `.github/workflows/ban-quyen.yml` thứ Hai hằng tuần (ghim SHA, quyền theo job).
  Mục 3: NOTICE/LICENSE không đổi, vẫn nguyên văn cuối trang. Mục 4: `Tác giả: TsuMIND + 250 người đóng góp` (tiếng Việt theo ADR-0021;
  tsumind.com đang ghi 240 - chênh do khác cách đếm, xem phiếu BQ1C nếu cần). Mục 5: a11y Sáng/Tối 0 lỗi, theme 0 lỗi, không chữ "do AI".
  AGENTS.md B.4/B.5 sửa cùng PR.
- 10/12/2026 - lotus-share (Claude): gộp #166 (`bb30f9d4`; rà opus độc lập ĐẠT, 2 góp ý nhẹ đã sửa), deploy production thành công,
  `lotus.tsumind.com/ban-quyen/` hiện "Tác giả: TsuMIND + 250 người đóng góp". Lệch số trên tsumind.com (240) ⇒ phiếu LO-0032 gửi
  `~/projects/tsudev/logs/handover/` + đã nhắn. ĐÓNG.
