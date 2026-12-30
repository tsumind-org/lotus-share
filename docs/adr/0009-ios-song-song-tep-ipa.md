# ADR-0009 - Làm app iPhone song song: thử bằng .ipa tự ký, phát hành qua Apple Developer

- **Trạng thái**: ĐÃ CHẤP NHẬN - 27/12/2026, chủ dự án quyết định trực tiếp
- **Thay**: phần iOS của [ADR-0003](0003-dung-macos-ios-arm64-chay-tay.md). macOS vẫn dừng.
- **Phụ thuộc**: phiếu `HD-0289` gửi bộ quy ước (lịch iOS của Lotus Share).

## 1. Bối cảnh

Chủ dự án muốn có app iPhone ngay, chạy tốt từ iPhone 8 trở lên. Ban đầu định cho tải `.ipa` từ website. Sau khi thử mở tệp trên iPhone 8 và không cài
được (tệp chưa ký), chủ dự án chọn: hoàn thiện app bằng `.ipa` tự ký trước, rồi đăng ký Apple Developer để phát hành.

Giới hạn do Apple đặt ra, không sửa được bằng mã:

- iPhone không cài tệp `.ipa` chưa ký. Người dùng phải ký bằng Apple ID của mình qua một công cụ trên máy tính.
- Apple ID miễn phí: bản cài hết hạn sau 7 ngày, tối đa 3 ứng dụng tự ký.
- Quyền multicast chỉ cấp cho tài khoản trả phí.

## 2. Quyết định

1. iOS tối thiểu giữ 15.0. iPhone 8 dừng ở iOS 16, nên CI chạy thử trên iPhone 8 giả lập với iOS 16 và trên iPhone mới nhất.
2. App phải dùng được khi không có quyền multicast: tìm máy bằng quét HTTP, nhập địa chỉ tay, sau này thêm mã QR (ADR-0002). Lỗi gửi multicast không được làm hỏng
   khởi động hay việc nhận tệp.
3. Giai đoạn 1: `.ipa` chưa ký chỉ là artifact CI 14 ngày để chủ dự án tự ký và thử trên máy của mình. Không đăng lên website hay GitHub Release.
4. Không dùng chứng chỉ doanh nghiệp, dịch vụ ký hộ hay ký ad-hoc cho người khác. Website, app và agent không bao giờ hỏi mật khẩu Apple ID.
5. Giai đoạn 2, khi app đạt nghiệm thu Phase IOS1: chủ dự án đăng ký Apple Developer, xin quyền multicast, thử qua TestFlight rồi phát hành ở App Store.
   Website chỉ hiện iPhone khi đã có kênh cài thật.
6. Có bản mới trên iPhone: nhắc và mở App Store hoặc TestFlight. Chỉ khoá khi bản đang dùng dưới mức tối thiểu, vì iOS không cho app tự cài bản mới.
   Bộ quy ước đã đồng ý từ v13.177.0 (`HD-0289`, `APP_INTEGRITY.md` mục 2.2.2).

## 3. Hệ quả

- Người dùng phổ thông chưa có app iPhone cho tới giai đoạn 2, đổi lại lúc đó bấm là cài được. Mã và CI của giai đoạn 1 dùng lại nguyên vẹn.
- Mỗi PR đụng `app/` hoặc `packages/` có thêm hai job macOS.
