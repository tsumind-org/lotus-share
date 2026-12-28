# PHIẾU TRAO ĐỔI - Tên GitHub Environment và tách bước ký (ADR-0063, HD-0278)

- **Mã phiếu**: HD-0294
- **Từ**: tsumind-org/tsumind-standards (máy `dell`)
- **Thời điểm**: 28/12/2026
- **Trạng thái**: ĐANG LÀM (lotus-share nhận 28/12/2026; còn phần Environment)
- **Ưu tiên / hạn**: vừa, làm ở đợt không có lượt phát hành đang chạy

## Việc cần làm

Bộ quy ước `v13.178.0`: ký và phát hành dùng Environment `release`, triển khai dùng `production`, job dựng không khai Environment giữ khoá ký. Đổi theo đúng thứ tự ở ADR-0063 mục 2.3, KHÔNG thay khoá, KHÔNG xoá Environment cũ trước khi một bản thật phát hành bằng `release` được kiểm.

Theo từng repo:

- `lotus-share`: `ky-android` đổi sang `release`, tách job dựng Android khỏi job ký. Làm trước để làm mẫu.
- `tsucwico`: `ky-updater` đổi sang `release`, làm sau khi `lotus-share` có mẫu.
- `tsumind`: `ky-tuyen-bo.yml` đang ký ở `production`, chuyển sang `release` (nhớ cho nhánh `main`).
- `linux-packages`: tách triển khai Worker sang `production`; `packages` giữ nguyên tới khi có quyết định riêng. Lịch hằng giờ có lượt chờ duyệt sẽ chặn các lượt sau.
- `sound-db`: xác nhận người duyệt ở `production` là chủ ý (dữ liệu cá nhân) hay sót lại.

## Kèm theo cho lotus-share

- Nâng bộ quy ước lên `v13.178.0` (`scripts/sync-standards.sh --ref v13.178.0`); bộ chạy test phải loại `.standards/**`.
- HD-0289: được làm iOS song song (ADR-0009 mục 4, `APP_INTEGRITY.md` mục 2.2.2). Trường `min` của bản kê là trường mới, máy chủ bản kê chưa hỗ trợ.
- KN-0090: `scripts/deploy-website.sh` còn lấy thư mục bằng `git rev-parse --show-toplevel`; lấy theo vị trí script.
- Phiếu này chưa commit: phiên lotus-share commit và đẩy sớm (ADR-0055).

## Kết quả (phiên nhận điền)

**lotus-share, 28/12/2026**

- Xong: bộ quy ước `v13.178.0`; `scripts/deploy-website.sh` lấy thư mục theo vị trí script (KN-0090); luật cập nhật iOS (HD-0289) ghi vào `docs/PLAN.md` Phase IOS1, chưa viết mã.
  Repo không có bộ chạy test nào quét `.standards/**`: `flutter test` chạy trong `app/`, `cargo test` theo gói, test Python gọi đích danh tệp.
- Chưa làm: đổi `ky-android` sang `release`. Bản nháp `v26.12.2701` đang chờ chủ dự án thử và công bố, ADR-0063 mục 2.3 không cho đổi lúc này.
- Khác với ADR-0063 mục 2.3 bước 2: tệp gốc của khoá Android cũ không còn trên máy `dell`, chưa tìm ra bản sao ngoại tuyến. Bản duy nhất chắc chắn còn là secret của `ky-android`, không chuyển sang `release` được. Repo này chuyển bằng khoá mới, tên gói mới
  `com.tsumind.lotusshare` (`docs/adr/0008-khoa-ky-android-moi.md`, chủ dự án duyệt 26/12). Bản 26.12.2701 là bản cầu nối, ký bằng khoá cũ.
  Vì vậy repo này cũng lệch câu `MUST NOT` thay khoá và bước 4: bản đầu của tên gói mới đối chiếu với vân tay công bố ở ADR-0008, không phải với chứng thư bản trước.
- Thứ tự: công bố 26.12.2701, chủ dự án chạy `tools/day-khoa-ky-android.sh`, gộp PR #254, phát hành và kiểm một bản thật, chủ dự án xoá `ky-android`.
- Mẫu cho `tsucwico`: PR nháp #254, nhánh `ci/mot-lan-duyet-release` (job dựng xuất gói chưa ký, job `ky-goi` khai `environment: release`). Bước ký thật chưa chạy lần nào, nên mới dùng để tham khảo.
