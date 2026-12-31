# Nhật ký thay đổi - Lotus Share

## 26.12.3102 - 31/12/2026

- **Android: ứng dụng mới, cài cạnh ứng dụng cũ**. Android không tự chuyển dữ liệu giữa hai ứng dụng.
  - Đang dùng 26.12.2701: làm theo hướng dẫn hiện trong ứng dụng, gồm xuất dữ liệu, cài bản mới, mở bản mới rồi gỡ bản cũ.
  - Đang dùng 26.12.2502: bấm Cập nhật ngay để lên 26.12.2701, rồi làm theo hướng dẫn ở bản đó.
  - Đang dùng 26.11.1901 trở về trước: các bản này chưa xuất được dữ liệu, đừng gỡ. Tải 26.12.2701 tại lotus.tsumind.com/tai/android-chuyen-tiep, cài đè lên, rồi làm theo hướng dẫn.
  - Tệp sao lưu có thiết bị yêu thích và cài đặt chung. Tên và kiểu thiết bị, cổng, mã PIN, Lưu nhanh, danh sách mạng và thư mục lưu cần đặt lại; lịch sử nhận không chuyển
    được. Máy khác đã lưu thiết bị này cần lưu lại.
  - Mở bản mới khi bản cũ còn trên máy thì được nhắc một lần để nhập dữ liệu và gỡ bản cũ.
- Android: chia sẻ tệp từ ứng dụng khác luôn tìm máy nhận, kể cả khi Lotus Share đang mở sẵn.
- Android: thông báo chạm để mở lại sau khi cập nhật được hiện lại nếu hệ thống xoá mất.
- Dừng, đổi tên hoặc cổng rồi bấm Bắt đầu thì máy khác thấy ngay tên và cổng mới.
- Mạng Wi-Fi đã chặn không còn hiện ở trang Nhận và không còn bị quét.
- Máy khác gửi tới khi màn gửi vừa xong còn mở: màn đó không còn hiện sai, nút Hoàn thành không còn đóng nhầm lượt nhận. Trên máy tính, màn hình vẫn giữ sáng cho lượt truyền mới.
- Hộp thoại Mở tệp tin hết giờ không còn đóng nhầm màn vừa mở.
- Cỡ chữ lớn không còn đẩy nút ra khỏi màn Nhận.
- CLI: gửi tới địa chỉ IP không còn báo thiếu máy nhận khi máy đó trả lời chậm.

## 26.12.2701 - 27/12/2026

- **Android**: chuẩn bị chuyển sang ứng dụng mới. Một bản Android sắp tới sẽ cài thành ứng dụng riêng, nằm cạnh ứng dụng này; Android không tự
  chuyển dữ liệu sang. Khi tới lúc, ứng dụng này sẽ hướng dẫn từng bước: xuất dữ liệu, cài bản mới, mở bản mới rồi gỡ bản cũ. Hãy cài
  bản này trước để được hướng dẫn.
- Kiểm tra bản mới bằng danh sách phiên bản có chữ ký; ứng dụng đang mở lâu cũng được kiểm lại, và chờ gửi/nhận tệp giữa hai ứng dụng xong mới dừng (không chờ
  lượt tải qua liên kết web).
- Khi cần cập nhật, ứng dụng dừng hẳn việc gửi, nhận và tìm thiết bị cho tới khi cập nhật xong.
- Tìm thiết bị ngay khi vừa mở ứng dụng hoặc vừa đổi mạng không còn bị bỏ qua.
- Windows: nhận ra ứng dụng đang chạy cả khi đã tắt nhận tệp, và khi mở hai lần gần như cùng lúc.
- Android: bấm Thử lại khi cập nhật thì hiện màn hình cài mới, không quay về màn hình cũ.

## 26.12.2502 - 25/12/2026

- **Lần này cần tải và cài tay một lần**: bản 26.11.1901 chỉ báo có bản mới và mở trang tải, chưa tự cài được (cài qua Scoop,
  APT hay DNF thì nâng bằng chính công cụ đó). Từ bản này
  trở đi, bản Windows cài bằng bộ cài hoặc Scoop và bản Android tự cập nhật được; bản khác mở trang tải.
- **Bắt buộc cập nhật**: khi có Internet và đã có bản mới, ứng dụng bản cũ dừng lại cho tới khi cập nhật; vẫn xuất được dữ liệu.
  CLI chỉ nhắc, và dừng khi bản đang dùng đã ngừng hỗ trợ.
- **Cập nhật một chạm** (Windows, Android): bấm Cập nhật ngay, ứng dụng tự tải, kiểm chữ ký rồi cài và mở lại; trên Android có thể
  cần chạm thông báo để mở lại. Gói bị sửa hoặc cũ hơn bản đang chạy bị từ chối. Bản quá cũ có huy hiệu nhắc trên biểu tượng.
- CLI: thêm lệnh `lotus-share-cli update`, cùng cách kiểm chữ ký.
- **Windows**: bộ cài mới không cần quyền quản trị, cài vào thư mục `TsuMIND` của người dùng; cài đặt, thiết bị yêu thích và danh tính
  thiết bị được chép sang. Chỉ hỏi quyền quản trị một lần để mở tường lửa (bỏ chọn được) hoặc để gỡ bản cũ cài cho cả
  máy; cập nhật trong ứng dụng không hỏi.
- Windows: mở lại ứng dụng khi đang thu ở khay thì hiện đúng cửa sổ đang chạy; trước đây có lúc mở thêm cửa sổ thứ hai không nhận được
  tệp.
- Android: báo khi ứng dụng đang chạy không phải bản chính thức.
- Nút Dán, Xoá và đếm ký tự khi gửi văn bản; tự tìm lại thiết bị sau khi đổi mạng.
- Sao lưu ra tệp: xuất và nhập thiết bị yêu thích cùng cài đặt không gắn với máy.
- Hỏi trước khi mở liên kết ra ngoài ứng dụng; liên kết do máy khác gửi chỉ mở được khi là `https`.
- Kênh truyền ưu tiên trao đổi khoá chống máy tính lượng tử (`X25519MLKEM768`), vẫn nói chuyện được với bản 26.11.1901.
- Giao diện và logo Lotus mới; tên thương hiệu đổi từ TsuDEV thành TsuMIND, website chuyển sang lotus.tsumind.com.
- Tạm dừng bản macOS và iOS. Windows trên chip ARM64 dùng bản x64.
- Gói APT/RPM khai thêm thư viện `libGLESv2`: máy thiếu thư viện này trước đây không mở được ứng dụng.
- Gỡ nút và trang Ủng hộ khỏi ứng dụng và website. Lotus Share miễn phí, không nhận góp tiền.
- **Bảo mật** (rà theo các advisory công khai của dự án gốc): thiết bị khác trong mạng không còn mạo danh được thiết bị
  yêu thích / đã ghép đôi qua kênh không mã hóa hoặc khi đang chia sẻ qua trình duyệt; hộp thoại Yêu thích và nhập địa
  chỉ lấy danh tính từ chứng chỉ; yêu cầu quá lớn bị từ chối; máy chủ signaling không còn tin `X-Forwarded-For`.
  Thông báo lỗi kết nối không còn kèm mã PIN; văn bản dài quá 64.000 byte do máy khác gửi tới hiện như một tệp để bạn
  chọn nhận, không còn làm đứng ứng dụng.

## 26.11.1901 - 19/11/2026

- **Sửa lỗi nghiêm trọng của 26.11.1801: ứng dụng không mở được** (Windows, Linux, macOS, Android - hiện màn hình lỗi
  "codegen version (2.12.0) should be the same as runtime version (2.13.0)"). Nguyên nhân: lần nâng phụ thuộc trước bản
  26.11.1801 nâng một thư viện cầu nối Dart-Rust lệch với mã sinh. Đã ghim lại, thêm kiểm tra tự động chặn lệch. CLI
  `lotus-share-cli` không bị ảnh hưởng. Giao thức không đổi.

- Người dùng mới: lần đầu mở theo **ngôn ngữ và chế độ sáng/tối của hệ thống** (ngôn ngữ chưa có bản dịch => tiếng
  Anh). Máy đã cài mà chưa từng đổi thì giữ nguyên tiếng Việt + giao diện Tối như trước.
- Website lotus.tsudev.com: lần đầu vào theo chế độ sáng/tối của máy.
- Tên thương hiệu hiển thị `TsuDEV` (dòng bản quyền, nhà phát hành trong bộ cài và thông tin tệp `.exe`).
- Siêu dữ liệu ứng dụng (iOS, bản web, dòng bản quyền tệp cài) chỉ ghi tên Lotus Share.

## 26.11.1801 - 18/11/2026

- **Số phiên bản mới** theo quy ước chung của tsudev: `26.11.1801` (năm.tháng.ngày + thứ tự trong ngày) thay cho
  `2.0.0-lotus.7`. Bản đã cài vẫn nhận ra đây là bản mới hơn; giao thức không đổi, nói chuyện được với 2.0.0.
  Tên tệp tải về đổi theo khuôn `lotus-share_26.11.1801_windows-x64-setup.exe` (AppImage giữ tên cũ để tự cập nhật).
- CLI `lotus-share-cli` kiểm bản mới lúc khởi động như ứng dụng: bản quá cũ dừng kèm hướng dẫn cập nhật, có bản mới
  thì nhắc một dòng; bỏ kiểm bằng `--khong-kiem-cap-nhat` hoặc `LOTUS_SHARE_KHONG_KIEM_CAP_NHAT=1`. `--version` và
  thông tin tệp `.exe` Windows hiện đúng phiên bản sản phẩm.
- Nâng các phụ thuộc Rust/Dart trong phạm vi tương thích; CI chặn mọi cảnh báo clippy của lõi Rust.

## 2.0.0 (lotus.7)

Lotus Share trở thành sản phẩm độc lập của tsudev, có giao thức mạng, cấu hình và định danh riêng.

- **Giao thức riêng**: cổng 53420, nhóm multicast `224.0.0.168` / `ff12::1075:5ea0`, đường dẫn `/api/lotus/v2/`.
  Thiết bị chạy Lotus Share 1.x hoặc ứng dụng khác không còn thấy máy chạy 2.0: hãy cập nhật mọi thiết bị.
- **Bắt buộc cập nhật**: mở bản đã quá cũ sẽ hiện hộp thoại yêu cầu cập nhật trước khi dùng tiếp; bản mới hơn
  (không bắt buộc) hiện thông báo có thể bỏ qua. Không có Internet thì ứng dụng vẫn dùng được như bình thường.
- **Sửa "không thấy máy Linux"**: ứng dụng luôn quét mạng con sau 1 giây, kể cả khi đã thấy thiết bị khác (trước
  đây thấy điện thoại là bỏ quét, nên máy mà multicast không tới được không bao giờ hiện).
- Linux: Cài đặt > Khắc phục sự cố > Sửa lỗi tự động mở cổng trên ufw/firewalld; công cụ `chan-doan-mang.sh` trong
  gói tar.gz.
- Windows: tệp cấu hình riêng `%APPDATA%\Lotus Share\settings.json`, không còn đọc cấu hình của ứng dụng khác (nguyên
  nhân tên thiết bị tiếng Anh kiểu "Strategic Tomato"). Lần đầu mở bản 2.0 trên Windows: tên thiết bị, thiết bị yêu
  thích, lịch sử nhận được tạo mới.
- Tên thiết bị ngẫu nhiên tiếng Anh tự đổi sang tiếng Việt; tên tự đặt giữ nguyên.
- Cổng, nhóm multicast, thiết bị yêu thích đã lưu theo giá trị cũ tự chuyển sang giá trị mới.

## 1.18.2 (lotus.5) - 12/11/2026

- Khám phá thiết bị: gửi thêm broadcast có hướng song song multicast; Android giữ MulticastLock; card mạng ảo/VPN
  xếp cuối khi quét.
- Bộ cài Windows `-setup.exe`: tạo/xóa quy tắc tường lửa theo chương trình, tự gỡ bản `tsudev-lotus` cũ; công cụ
  "Lotus Share - Sửa lỗi kết nối" (`chan-doan-mang.ps1`).

## 1.18.2 (lotus.4) - 12/11/2026

- Thêm bản Windows ARM64 (bộ cài + ZIP), Linux ARM64 (AppImage + tar.gz), CLI Linux/Windows ARM64.

## 1.18.2 (lotus.3) - 12/11/2026

- Bảo mật (security fix): nâng `rustix` 1.1.4 -> 1.1.6, vá **RUSTSEC-2026-0486**.

- Đổi tên sản phẩm thành **Lotus Share**: định danh `com.tsudev.lotusshare`, logo riêng, tên gói `lotus-share`.
- Trang Ủng hộ chỉ mở `lotus.tsudev.com/ung-ho/`.

## 1.18.2 (lotus.2) - 10/11/2026

- Bản phát hành công khai đầu tiên: tiếng Việt mặc định, giao diện tối tím, gia cố mã PIN, vá phụ thuộc có lỗ hổng,
  SHA256SUMS ký Sigstore và chứng thực SLSA cho mọi tệp phát hành.
- Bảo mật (security fixes) - lỗ hổng công bố đã vá trong bản này: `rustls` 0.23.46 (**RUSTSEC-2026-0285, 0346, 0348,
  0349**), `rustls-webpki` 0.103.16 (**RUSTSEC-2026-0382**), `webpki-roots`/`webpki-root-certs` 1.0.11
  (**RUSTSEC-2026-0381, 0383**), `tokio` 1.54.1 (**RUSTSEC-2026-0386**), `h2` 0.4.20 (**RUSTSEC-2026-0258**), `lru`
  0.18.5 (**RUSTSEC-2026-0253**). Gia cố PIN: so sánh thời gian hằng, đếm lần sai theo khối /64 IPv6.
