# PHIẾU TRAO ĐỔI LIÊN DỰ ÁN - Áp workflow theo dõi advisory LocalSend (SECURITY_BASELINE mục 5, v13.100.0)

- **Mã phiếu**: HD-0222
- **Từ**: tsumind-org/tsumind-standards (phiếu cha KN-0064 của tsufiles) - **Đến**: tsumind-org/lotus-share
- **Thời điểm**: 16/12/2026
- **Trạng thái**: MỞ (workflow xong 24/12/2026, chờ bản phát hành)
- **Ưu tiên / hạn**: CAO - LocalSend đã công bố 10 advisory, 6 trong số đó ngày 11-14/12/2026

## 1. Bối cảnh

Bộ quy ước `v13.100.0` (`SECURITY_BASELINE.md` v3.30.0 mục 5): repo fork/hard fork, kể cả đã thôi gộp mã gốc và tự vá (AGENTS.md B.5 của
repo này), `MUST` có workflow theo lịch đọc advisory + bản phát hành của dự án gốc và mở issue khi có mục mới. Lỗi trong mã kế thừa từ
LocalSend vẫn là lỗi của Lotus Share, và gốc đã công bố chúng công khai.

Advisory đã công bố của `localsend/localsend` (đo 16/12/2026, bản gốc mới nhất `v1.19.1`):

| Mã | Mức | Công bố | Chủ đề |
| --- | --- | --- | --- |
| GHSA-424h-5f6m-x63f | critical | 01/08/2025 | MitM qua khám phá thiết bị UDP không xác thực |
| GHSA-f7jp-p6j4-3522 | high | 25/02/2025 | Path traversal ở endpoint tải lên |
| GHSA-hxmj-fjxh-v795 | high | 11/12/2026 | Chia sẻ web tắt xác thực peer, chặn tệp của thiết bị yêu thích |
| GHSA-g8j5-p8c8-3chp | high | 14/12/2026 | Chèn lệnh qua tên tệp nhận ở "Show in folder" trên Linux |
| GHSA-34v6-52hh-x4r4 | medium | 30/01/2026 | Stored XSS ở giao diện chia sẻ web qua tên tệp |
| GHSA-7f73-vp29-vq5m | medium | 14/12/2026 | DLL hijacking trên Windows |
| GHSA-g5c4-q232-hhq8 | medium | 14/12/2026 | Hộp thoại Yêu thích tin danh tính TLS trong thân phản hồi |
| GHSA-8873-jx33-49rq | medium | 14/12/2026 | Đệm thân JSON không giới hạn - cạn bộ nhớ |
| GHSA-w25f-p33v-mqf4 | medium | 14/12/2026 | Tin `X-Forwarded-For` - mạo danh phòng signaling |
| GHSA-53x4-9v7p-v8cg | medium | 14/12/2026 | CLI 1.18.x chèn chuỗi thoát terminal |

## 2. Việc / đề xuất cụ thể

- [ ] Rà TỪNG mã trên với mã Lotus Share còn giữ (giao thức v2 đã đổi, nhưng mã nhận tệp, tên tệp, chia sẻ web, Yêu thích, DLL Windows,
      Linux "mở thư mục" có thể còn); vá hoặc ghi "không ảnh hưởng: <lý do>". Mức cao trở lên chạm mã còn giữ = lỗ hổng của Lotus Share
      (vá + phát hành theo `SECURITY.md`).
- [ ] Chép mẫu `.standards/templates/advisory-goc/` (sau khi đồng bộ >= `13.100.0`): workflow, `tools/kiem-advisory-goc.py`,
      `docs/upstream-advisories.json` với `"goc": "localsend/localsend"`, `ban_goc_da_ra` = bản gốc đã rà CHANGELOG.
- [ ] Gộp xong chạy `workflow_dispatch`, thêm vào danh sách giám sát bot theo lịch (`SECURITY_BASELINE.md` mục 12.10).
- [ ] Ghi ngoại lệ nhỏ vào AGENTS.md B.5: được phép nêu mã GHSA của LocalSend trong `docs/upstream-advisories.json` (dữ liệu bảo mật, không
      phải thương hiệu); nếu chủ dự án không đồng ý thì báo lại bộ quy ước.

## 3. Bằng chứng

- `GET /repos/localsend/localsend/security-advisories?state=published` (10 mục), `releases/latest` = `v1.19.1`.
- Mẫu gốc: tsufiles PR #352; phiếu cha `tsumind-standards/logs/handover/20261216_KN-0064_*.md`.

## 4. Bài học rút ra

- Thôi gộp mã gốc không có nghĩa thôi theo dõi bảo mật của gốc - lỗi kế thừa vẫn công khai.
- Lỗi cùng lớp đi thành chùm (gốc công bố 6 mã trong 4 ngày): rà cả chùm, không chỉ mã nổi bật.

## 5. Phương án và lý do (bắt buộc với phiếu XD)

Không áp dụng.

## 6. Tiêu chí xong

- Mọi mã trên có dòng `xu_ly` trong `docs/upstream-advisories.json`; workflow chạy xanh trên `main`.

## 7. Kết quả (phiên nhận điền)

- **Đã làm**: rà đủ 10 mã với mã còn giữ; bản vá ở nhánh `fix/danh-tinh-thiet-bi` (rà độc lập opus ĐẠT).

| Mã | Kết luận |
| --- | --- |
| GHSA-424h-5f6m-x63f | Đã có bản sửa kế thừa (gốc 1.18.0: TLS ghim chứng thư) |
| GHSA-f7jp-p6j4-3522 | Không ảnh hưởng: `sanitizeRelativeName` (app), `unique_path` (CLI) chặn thoát thư mục |
| GHSA-hxmj-fjxh-v795 | CÓ ẢNH HƯỞNG (cao) - đã vá, chờ phát hành |
| GHSA-g8j5-p8c8-3chp | Không ảnh hưởng: `dbus-send` nhận danh sách đối số, `OpenFile.open` Linux dùng `Process.run` (không qua shell) |
| GHSA-34v6-52hh-x4r4 | Không ảnh hưởng: `download.html` dùng `escapeHtml` |
| GHSA-7f73-vp29-vq5m | Không ảnh hưởng: gốc sửa từ 1.16.0, mã kế thừa mới hơn |
| GHSA-g5c4-q232-hhq8 | CÓ ẢNH HƯỞNG - đã vá |
| GHSA-8873-jx33-49rq | CÓ ẢNH HƯỞNG - đã vá (64 KiB / 16 MiB) |
| GHSA-w25f-p33v-mqf4 | Có trong `server/` (không triển khai) - đã vá |
| GHSA-53x4-9v7p-v8cg | Không ảnh hưởng: CLI lọc ký tự điều khiển (`sanitize.rs`) |

- **24/12/2026** (nhánh `ci/advisory-goc`): workflow `advisory-goc.yml`, `tools/kiem-advisory-goc.py`, `docs/upstream-advisories.json` (10 mã,
  `ban_goc_da_ra` = `v1.19.1`), ngoại lệ ở AGENTS.md B.5. Rà commit gốc từ lần gộp cuối (12/11/2026, `2e7ef197`) tới `v1.19.1`:

| Commit gốc không có advisory | Kết luận |
| --- | --- |
| #3724 lỗi HTTP kèm URL có mã PIN | CÓ ẢNH HƯỞNG - tự vá ở `ClientError` (app + CLI + nhật ký, cả token tải lên) |
| #3737 tin nhắn quá dài làm đứng giao diện | CÓ ẢNH HƯỞNG - tự vá: quá 64.000 byte thì hiện như tệp (app + CLI) |
| #3754, #3850 danh tính người gửi, Yêu thích | Đã vá ở #201 |
| #3738 biểu tượng RPM có setuid | Không ảnh hưởng: gói RPM dựng ở `linux-packages`, không dùng flutter_distributor |
| #3801 CLI để lại tệp dở khi tải lên đứt | Có, không phải lỗ hổng - chưa làm |
| #3726 thời hạn nối 5 giây cho client đã ghim | Có, không phải lỗ hổng - chưa làm |

- **Còn**: phát hành bản vá (HD-0222 chỉ đóng khi bản có #201 đã ra).
- **Lỗi nhỏ có sẵn, chưa làm** (rà độc lập): thêm Yêu thích bằng IP nhập tay là tin lần đầu; chế độ HTTP máy khai `protocol: https`
  giả làm thiết bị thật không dùng được tới khi khởi động lại; so vân tay chưa chuẩn hoá hoa/thường; app chưa giới hạn tin nhắn
  văn bản (> 16 MiB nay nhận `413`).
- **Ngày**: 16/12/2026
