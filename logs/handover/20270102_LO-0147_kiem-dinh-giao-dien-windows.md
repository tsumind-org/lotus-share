# PHIẾU LỖI KIỂM ĐỊNH - lotus-share 26.12.2701: cài bằng tiếng Việt nhưng phần mềm mở ra tiếng Anh

- **Mã phiếu**: LO-0147
- **Từ**: tsumind-org/tsumind-kiem-dinh - **Đến**: tsumind-org/lotus-share
- **Thời điểm**: 13:12 02/01/2027
- **Trạng thái**: MỞ
- **Mức**: vừa
- **Tiêu chí**: I1, I3, I8, U2
- **AKB**: không

## 1. Người dùng gặp gì

1. Trên Windows tiếng Anh, cửa sổ đầu hiện "Receive", "Send", "Settings", "Receive via link" và tên máy "Tidy Pumpkin".
   `app/lib/provider/persistence_provider.dart` gọi `useDeviceLocale()` khi chưa chọn ngôn ngữ, còn trên `main`. `PRODUCT_POLICY.md` mục 1
   (từ v6.0.0) yêu cầu lần chạy đầu luôn tiếng Việt, không dò ngôn ngữ hệ thống; repo fork đổi mặc định sang tiếng Việt.
2. Bộ cài dùng ảnh hộp kèm đĩa CD mặc định của Inno Setup, 7 bước.
3. Mục gỡ cài đặt tên "Lotus Share phiên bản 26.12.2701" vì thiếu `UninstallDisplayName`.
4. Logo lớn có nền lưới điểm và quầng sáng chiếm gần nửa màn đầu, trong khi trạng thái ("đang sẵn sàng nhận", tên mạng) không hiện.

Hộp chọn ngôn ngữ ở đầu bộ cài đã sửa ở PR #287, không báo lại.

## 2. Tái hiện

- Tệp thử: `lotus-share_26.12.2701_windows-x64-setup.exe` - SHA-256 `273F4C20729BC6F99D611213F5599E547AF5D6ABF32DEC43BB54396C743411ED` (khớp `SHA256SUMS.txt`)
- Máy: Windows Server 2025 sạch trên GitHub Actions, 1920x1080, tỉ lệ 100%, tiếng Anh
- Các bước: mở tệp, bấm nút mặc định ở từng màn, chụp màn đầu sau khi phần mềm mở 20 giây

## 3. Bằng chứng

- Ảnh từng bước và `bao-cao.json`: repo `tsumind-org/tsumind-kiem-dinh`, workflow "Giao diện Windows", lượt 53256987566, artifact `giao-dien-lotus-share`.

## 4. Gợi ý hướng sửa

Chủ dự án yêu cầu ngày 02/01/2027: bộ cài và phần mềm sau khi cài phải gọn, sạch, tối giản, ưu tiên bố cục kiểu phần mềm diệt virus
Kaspersky, không mang dáng mẫu do AI sinh. Chỉ học nguyên tắc bố cục, không chép logo, màu nhận diện, hình hay câu chữ của hãng khác.

- Chưa chọn ngôn ngữ thì đặt tiếng Việt; tên máy mặc định sinh bằng tiếng Việt.
- Thêm `UninstallDisplayName={#MyAppName}`, `WizardImageFile`, `WizardSmallImageFile`, `DisableReadyPage=yes`.
- Màn "Nhận": một câu trạng thái ("Sẵn sàng nhận, cùng mạng <tên>"), tên máy, một nút. Bỏ nền lưới và quầng sáng, thu logo về cỡ biểu tượng.

Gợi ý, không bắt buộc. Chuẩn nút và nền hiện hành (`DESIGN_SYSTEM.md` 5.1) chưa đổi; kiểm định đã gửi đề xuất cho `tsumind-standards`,
nên phần đổi kiểu dáng chờ chuẩn mới, phần lỗi chức năng và câu chữ làm được ngay.

## 5. Tiêu chí xong

- [ ] Cài mới trên Windows tiếng Anh: phần mềm mở ra tiếng Việt.
- [ ] Không còn ảnh mặc định của Inno Setup; mục gỡ cài đặt tên "Lotus Share".
- [ ] Màn đầu nói rõ máy đang sẵn sàng nhận hay không.
- [ ] Kiểm định chụp lại trên bản đã phát hành và xác nhận.

## 6. Bài học rút ra

- Thử bộ cài từ tệp người dùng tải về, tới khi thấy cửa sổ phần mềm, không dừng ở "cài xong".

## 7. Kết quả (phiên nhận điền)

- **Đã làm**: #289 mặc định tiếng Việt, ảnh bộ cài và tên gỡ riêng; #290 bỏ màn giấy phép và thư mục, còn 2 lần bấm.
- **Còn lại**: chưa nhìn trên Windows thật; màn "Nhận" chưa đổi bố cục và kiểu phẳng.
- **Ngày**: 02/01/2027
- **Kiểm định đo lại**: chờ bản phát hành kế.
