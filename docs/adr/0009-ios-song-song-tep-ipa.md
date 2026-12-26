# ADR-0009 - Làm app iPhone song song, phát tệp .ipa ở website

- **Trạng thái**: ĐÃ CHẤP NHẬN - 27/12/2026, chủ dự án quyết định trực tiếp
- **Thay**: phần iOS của [ADR-0003](0003-dung-macos-ios-arm64-chay-tay.md). macOS vẫn dừng.
- **Phụ thuộc**: phiếu `HD-0289` gửi bộ quy ước. Bộ quy ước đang cấm đăng `.ipa` ngoài App Store, nên chưa đăng tệp nào trước khi có ngoại lệ ở đó.

## 1. Bối cảnh

Chủ dự án muốn có app iPhone ngay, chạy tốt từ iPhone 8 trở lên, tải từ website của dự án, chưa đăng ký Apple Developer.

Giới hạn do Apple đặt ra, không sửa được bằng mã:

- iPhone không cài tệp `.ipa` chưa ký. Người dùng phải ký bằng Apple ID của mình qua một công cụ trên máy tính.
- Apple ID miễn phí: bản cài hết hạn sau 7 ngày, tối đa 3 ứng dụng tự ký.
- Quyền multicast chỉ cấp cho tài khoản trả phí.

## 2. Quyết định

1. iOS tối thiểu giữ 15.0. iPhone 8 dừng ở iOS 16, nên CI chạy thử trên iPhone 8 giả lập với iOS 16 và trên iPhone mới nhất.
2. App phải dùng được khi không có quyền multicast: tìm máy bằng quét HTTP, nhập địa chỉ tay, sau này thêm mã QR (ADR-0002). Lỗi gửi multicast không được làm hỏng
   khởi động hay việc nhận tệp.
3. `.ipa` dựng trên GitHub Actions, có mã băm và chứng thực nguồn gốc như các gói khác. Tên tệp có `chua-ky`.
4. Không dùng chứng chỉ doanh nghiệp, dịch vụ ký hộ hay ký ad-hoc cho người khác. Website, app và agent không bao giờ hỏi mật khẩu Apple ID.
5. Trang Tải về ghi giới hạn trước nút tải, kèm hướng dẫn từng bước.
6. Có bản mới trên iPhone: nhắc và mở trang Tải về. Chỉ khoá khi bản đang dùng dưới mức tối thiểu, vì iOS không cho app tự cài bản mới.
   Điểm này chờ bộ quy ước đồng ý (`HD-0289`); tới lúc đó giữ luật chung.

## 3. Hệ quả

- Người không rành công nghệ vẫn khó cài trên iPhone. Muốn "bấm là cài" thì cần Apple Developer (TestFlight hoặc App Store); mã và quy trình làm bây giờ dùng lại được.
- Mỗi PR đụng `app/` hoặc `packages/` có thêm hai job macOS.
