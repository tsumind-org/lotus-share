# ADR-0005: Provider rustls `aws-lc-rs` + ưu tiên trao đổi khoá hậu lượng tử

- **Trạng thái**: CHẤP NHẬN (15/12/2026, agent theo uỷ quyền chủ dự án - ADR-0018 bộ quy ước).
- **Phiếu**: `logs/handover/20261215_KN-0059.lotus-share_rustls-ring-va-axe-legacy.md` (con của KN-0059 bộ quy ước); Phase CN2 (`docs/PLAN.md`).
- **Chuẩn**: `LANGUAGE_SELECTION.md` v4.5.0 mục 5.5 điểm 1 (kênh mang dữ liệu bí mật `MUST` dùng provider có trao đổi khoá hậu lượng tử).

## 1. Bối cảnh

rustls 0.23.48 đánh dấu `rustls::crypto::ring::default_provider` lỗi thời vì `ring` không có trao đổi khoá hậu lượng tử; CI chạy
`clippy -D warnings` nên PR Dependabot nâng rustls sẽ đỏ. Kênh HTTPS/mTLS cổng 53420 mang NỘI DUNG tệp người dùng (D3) - kẻ ghi lại lưu
lượng hôm nay có thể giải mã sau này nếu trao đổi khoá chỉ là X25519 ("thu trước, giải sau").

## 2. Quyết định

1. Lõi (`packages/core`) và CLI chuyển rustls, tokio-rustls, rcgen sang feature `aws_lc_rs`; rustls bật `prefer-post-quantum` ⇒ nhóm
   trao đổi khoá đầu tiên là `X25519MLKEM768` (lai: X25519 + ML-KEM-768), X25519/secp256r1 cổ điển vẫn có.
2. Kênh truyền tệp **ghim provider tường minh** qua `crate::http::tls_provider()` ở `ClientConfig`, `ServerConfig` và cả hai bộ kiểm chứng
   thư (`WebPkiServerVerifier`/`WebPkiClientVerifier::builder_with_provider`). Lý do: `ring` vẫn được biên dịch (webrtc/dtls 0.13 kéo vào
   cho chia sẻ qua link), nên dựa vào provider mặc định của tiến trình có thể lặng lẽ rơi về `ring`. Test
   `http::tests::tls_provider_uu_tien_hau_luong_tu` chặn hồi quy.
3. Kênh cập nhật (`update/`, `cli/src/update_check.rs`) chỉ tải bản kê/gói công khai đã ký Ed25519 - dùng chung provider `aws-lc-rs` qua
   `install_default()` cho gọn (không cần ghim như kênh truyền tệp).
4. Chứng thư thiết bị giữ RSA 2048 (rcgen chỉ đổi backend), vân tay không đổi ⇒ không phải đổi giao thức, không nâng `toiThieu`.

## 3. Tương thích

- Bản Lotus Share cũ, TsuFiles, trình duyệt (chia sẻ qua link): client đề xuất `X25519MLKEM768`; bên kia không hỗ trợ ⇒ rustls thương lượng
  lại bằng HelloRetryRequest sang X25519 - chỉ thêm một vòng bắt tay, không lỗi. Test tích hợp `packages/core/tests/` (mẫu giao thức, ghim
  vân tay mTLS) chạy với provider mới.
- Đặc tả `docs/GIAO-THUC-LOTUS-V2.md` mục 5.1 ghi nhóm ưu tiên (thông tin, không bắt buộc với client khác).

## 4. Hệ quả

- Thêm `aws-lc-sys` (C, biên dịch qua `cc`; giấy phép ISC/Apache-2.0/OpenSSL - `cargo deny` đạt). Mã C này là thư viện mật mã được kiểm
  định (AWS-LC, nền FIPS), không phải mã mới tự viết - không trái quy tắc "cấm viết mới C/C++".
- Dựng thử MỌI đích phát hành (Windows x64/ARM64, Android 3 ABI, Linux x64/ARM64) bằng `release-lotus.yml` chạy tay trước khi gộp.
- Khi webrtc bỏ `ring` (dtls dùng provider chọn được) ⇒ gỡ `ring` khỏi cây phụ thuộc, xét lại mục 2 điểm 2.
