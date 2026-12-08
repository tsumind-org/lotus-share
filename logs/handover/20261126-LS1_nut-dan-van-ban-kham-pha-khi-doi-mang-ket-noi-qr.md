# PHIẾU YÊU CẦU LS1 - Nút "Dán" khi gửi văn bản, sửa triệt để "cùng mạng mà không thấy nhau" sau khi đổi Wi-Fi, kết nối bằng QR

- **Mã phiếu**: 20261126-LS1 - **Từ**: điều phối `projects-82`, 26/11/2026 - **Trạng thái**: MỞ
- **Yêu cầu chủ dự án (26/11/2026)**: (A) thêm nút **Dán** trong ô nhập của công cụ gửi văn bản; (B) khắc phục triệt để lỗi
  hai thiết bị cùng mở Lotus Share, ban đầu khác Wi-Fi, rồi một máy chuyển sang cùng Wi-Fi với máy kia mà **không thấy
  nhau**; (C) nâng cấp kết nối bằng **QR** để hai thiết bị không có mạng chung / khác Wi-Fi vẫn tìm thấy và kết nối được,
  mọi dữ liệu vẫn đi cục bộ, không ra internet.
- **Uỷ quyền**: tự chọn phương án, tự commit/push/mở PR/gộp khi CI xanh. Dừng hỏi khi gặp việc 👤 (thử thiết bị thật) hoặc
  cổng Bảo vệ bản quyền. Commit không ghi đồng tác giả AI.
- **Chuẩn**: tsudev-standards **v8.0.0** (đồng bộ `.standards` trước): `PRODUCT_POLICY.md` mục 3.8 + 7.1 (0 byte ra
  internet), `LOCAL_SYNC.md` (ghép đôi QR, so mã), `SECURITY_BASELINE.md`, `ACCESSIBILITY.md`. Phiếu kèm: `20261126-LG4`
  (bỏ nhắc đăng nhập tự động), `20261123-SEC1` (clipboard), `20261126-SEC3`.
- **Tài liệu nền trong repo**: `docs/vi/KHAM-PHA-THIET-BI.md` (cơ chế + 9 nguyên nhân đã sửa), `docs/vi/KIEN-TRUC-BAO-MAT.md`.

## A. Nút "Dán" trong ô gửi văn bản

Hiện trạng: `app/lib/widget/dialogs/message_input_dialog.dart` chỉ có `TextFormField` - muốn gửi nội dung đã sao chép
phải Ctrl+V hoặc nhấn giữ › Dán (khó trên điện thoại).

1. Thêm nút **Dán** (biểu tượng `content_paste` + nhãn "Dán"/"Paste", i18n đủ vi/en, chuỗi mới vào `strings*.i18n.json`,
   các ngôn ngữ khác rơi về en) **bên trong** ô nhập (suffix ở góc trên phải, hoặc hàng công cụ ngay dưới ô) - vùng chạm
   ≥ 48×48 dp, có `Semantics`/tooltip.
2. Hành vi: đọc `Clipboard.getData(Clipboard.kTextPlain)` **chỉ khi người dùng bấm** (không đọc lúc mở hộp thoại - quyền
   riêng tư + iOS hiện cảnh báo "đã dán"); chèn vào **vị trí con trỏ**, thay vùng đang chọn; ô trống thì đặt toàn bộ. Giữ
   nguyên văn bản (xuống dòng, emoji, Unicode tiếng Việt tổ hợp/dựng sẵn, khoảng trắng đầu cuối) - "dán chính xác".
   Bộ nhớ tạm rỗng/không phải văn bản ⇒ nút mờ hoặc snackbar ngắn "Bộ nhớ tạm không có văn bản" (phản hồi cú bấm, không
   tự hiện). Văn bản rất lớn: giới hạn theo giới hạn gửi văn bản hiện có, báo rõ khi bị cắt.
3. Cân nhắc thêm nút **Xoá** nội dung và đếm ký tự; hộp thoại `initialText` (chia sẻ từ app khác) vẫn chạy như cũ.
4. Desktop: Ctrl+V vẫn hoạt động; nút Dán hiện ở mọi nền tảng. Web share (nếu dùng chung) kiểm `navigator.clipboard`
   chỉ khi bấm.
5. Không ghi nội dung bộ nhớ tạm vào log/telemetry (SEC1). Test widget: dán vào ô trống, dán chèn giữa, dán thay vùng chọn,
   bộ nhớ tạm rỗng, chuỗi tiếng Việt + emoji + nhiều dòng giữ nguyên byte.

## B. "Cùng Wi-Fi mà không thấy nhau" sau khi đổi mạng - sửa triệt để

Kịch bản lỗi: PC và điện thoại cùng mở Lotus Share ở hai Wi-Fi khác nhau → một máy chuyển sang Wi-Fi của máy kia → hai máy
không thấy nhau (cho tới khi khởi động lại app).

**Giả thuyết đã thấy khi đọc mã (agent MUST kiểm chứng bằng tái hiện trước khi sửa):**

1. `app/lib/provider/local_ip_provider.dart` `InitLocalIpAction`: trên **Windows** nhánh `if (checkPlatform([windows])) {}`
   rỗng - không đăng ký nghe đổi mạng ⇒ danh sách IP (dùng cho quét HTTP 3 mạng con, `scan_facade.dart`) giữ IP mạng cũ.
2. `packages/core/src/multicast/mod.rs` `start()` gọi `socket::bind_multicast_sockets` **một lần** lúc khởi động: socket
   UDP và `join_multicast_v4` gắn với card mạng/IP của mạng cũ; đổi Wi-Fi ⇒ card mới không được join, gói thông báo vẫn
   gửi qua socket cũ (hoặc lỗi im lặng ở `send()` "Failing interfaces are..."). Cần kiểm thêm máy chủ HTTP(S) có bind
   `0.0.0.0` hay theo IP, và cổng 53420 có được giải phóng/bind lại sạch.
3. Danh sách thiết bị đã thấy có thể giữ mục cũ (IP mạng trước) và không quét lại khi mạng đổi.
4. Android: `MulticastLock` giữ từ `onStart` - kiểm còn hiệu lực sau đổi mạng; Android 10+ `ConnectivityManager`
   `NetworkCallback` thay vì chỉ `connectivity_plus`.

**Việc phải làm:**

1. Tái hiện có ghi log (cả hai chiều: PC đổi mạng, điện thoại đổi mạng; Wi-Fi → Wi-Fi, Wi-Fi → cáp, ngủ/thức máy).
2. Một nguồn sự kiện "mạng đã đổi" cho **mọi nền tảng**: Windows `NetworkInformation.NetworkStatusChanged` (hoặc so danh
   sách card định kỳ 3-5 giây khi app mở - chỉ đọc cục bộ, không gửi gói ra ngoài), Android `NetworkCallback`, iOS/macOS
   `NWPathMonitor`, Linux netlink/NetworkManager; có debounce ~1-2 giây.
3. Khi mạng đổi: dừng + **bind lại** socket multicast trên tập card mới (so khác biệt), cập nhật IP, xoá thiết bị không còn
   cùng mạng con, phát chuỗi thông báo lại (100 ms, 500 ms, 2 s) và chạy lại quét HTTP mạng con mới. Máy kia nhận thông báo
   ⇒ trả lời `register` như cũ ⇒ hai bên thấy nhau trong ≤ 5 giây, không cần khởi động lại app.
4. Nút **Làm mới** ở màn Gửi chạy cùng luồng này (phản hồi cú bấm).
5. Test: unit Rust cho rebind (card thêm/bớt, idempotent, không rò socket), test Dart cho provider (sự kiện đổi mạng ⇒
   dispatch Fetch + rescan, Windows có nguồn sự kiện); cập nhật `docs/vi/KHAM-PHA-THIET-BI.md` thêm **nguyên nhân 10** với
   cách sửa + cách kiểm; công cụ `chan-doan-mang.ps1/.sh` báo khi app đang bind trên IP không còn tồn tại.
6. 👤 Thử thật: Windows + Android, chuyển Wi-Fi theo kịch bản trên, ghi `logs/thu-thiet-bi/`.

## C. Kết nối bằng QR - khác mạng / không có mạng chung (chỉ cục bộ)

Nguyên lý cần nói thật trong giao diện + tài liệu: hai máy ở **hai mạng không nối với nhau** thì không gói nào đi được
nếu không có một **đường cục bộ chung**. QR làm hai việc: (1) bỏ qua bước khám phá - đưa thẳng địa chỉ + dấu vân tay để
kết nối ngay khi có đường; (2) dựng đường cục bộ chung khi chưa có (điểm phát Wi-Fi của một máy). Không dùng máy chủ
chuyển tiếp/internet (`PRODUCT_POLICY` 7.1).

1. **QR kết nối nhanh** (cùng mạng nhưng multicast bị chặn / cách ly một phần / mạng khác dải có định tuyến): máy nhận hiện
   QR chứa `lotus://connect?v=1&ips=<danh sách IP:cổng>&fp=<SHA-256 chứng thư TLS>&alias=<tên>&t=<mã một lần, hạn 5
   phút>`; máy gửi quét ⇒ thử lần lượt các IP, **ghim dấu vân tay** (từ chối nếu khác), xuất trình mã một lần ⇒ thêm vào
   danh sách thiết bị. Không chứa bí mật dài hạn.
2. **QR điểm phát cục bộ** (không có Wi-Fi chung / không có mạng): một máy bật điểm phát cục bộ không cần internet -
   Android `WifiManager.startLocalOnlyHotspot` (SSID + mật khẩu do hệ thống sinh), Windows Mobile Hotspot
   (`NetworkOperatorTetheringManager`, cần card hỗ trợ; báo rõ khi không hỗ trợ) - rồi hiện QR gồm chuỗi chuẩn
   `WIFI:T:WPA;S:<ssid>;P:<mật khẩu>;;` + thông tin của mục 1. Máy kia quét: Android 10+ dùng `WifiNetworkSpecifier`/gợi ý
   mạng để vào điểm phát (hỏi người dùng theo hệ điều hành), iOS dùng `NEHotspotConfiguration` (khi có Apple Developer -
   trước đó hướng dẫn người dùng tự vào Wi-Fi), rồi kết nối như mục 1. Tắt điểm phát khi xong/huỷ.
2b. **Ranh giới giao thức (AGENTS.md B.3, B.5)**: lược đồ `lotus://connect`, mã một lần và mọi đường dẫn API mới là
   phần **giao thức** - chủ dự án duyệt trước khi gộp; sửa `docs/GIAO-THUC-LOTUS-V2.md` + mẫu `docs/giao-thuc-mau/` cùng
   PR; ưu tiên bổ sung tương thích ngược trong `/api/lotus/v2/` (không nâng `toiThieu`); báo phiếu cho tsufiles nếu
   TsuFiles cần đọc QR.
3. Cân nhắc (ghi ADR, không bắt buộc ở PR đầu): Wi-Fi Direct (Android ↔ Android), Bluetooth LE để trao địa chỉ.
4. Bảo mật: mã một lần dùng một lần + hạn 5 phút, so dấu vân tay chứng thư (chống giả mạo trong cùng mạng), hiển thị tên
   thiết bị để người dùng xác nhận trước khi nhận tệp; nếu dùng mã so 6 chữ số thì theo `LOCAL_SYNC.md`. Ghi THREAT_MODEL:
   QR bị chụp lén, điểm phát giả, phát lại mã.
5. Giao diện: màn Nhận có nút **Hiện mã QR** và màn Gửi có nút **Quét mã QR** (camera xin quyền khi bấm - mục 3.8 không
   xin lúc mở đầu); có lối nhập tay địa chỉ như `address_input_dialog.dart` hiện có. Văn bản ngắn gọn: "Hai máy không cùng
   Wi-Fi? Bật điểm phát trên một máy rồi quét mã."
6. Test: phân tích/ký mã QR (phiên bản, hết hạn, sai dấu vân tay ⇒ từ chối), luồng thử nhiều IP, golden cho màn QR.
   👤 Thử thật: hai điện thoại không SIM/không Wi-Fi; PC + điện thoại khác Wi-Fi.

## D. LG4 (cùng đợt)

Đồng bộ `.standards` v8.0.0; rà không có lời nhắc đăng nhập/Pro/Ủng hộ/đánh giá app tự hiện (mục 3.8); khi nâng
`tsudev_ui` thì KHÔNG gắn `TsuSignInReminder`, gọi `removeLegacyLocalKeys`.

## E. Thứ tự + phát hành

1. PR 1: A (nút Dán) - nhỏ, gộp sớm. 2. PR 2: B (đổi mạng) + tài liệu nguyên nhân 10. 3. PR 3: C mục 1 (QR kết nối
   nhanh); PR 4: C mục 2 (điểm phát) + ADR. Mỗi PR CI xanh; phát hành theo khuôn V1 (`v26.M.DDNN`) khi A + B xong.
4. Cuối mỗi phiên: điền mục F, cập nhật `logs/STATE.md`, akb close + `akb sync --project lotus-share`, báo điều phối
   (`SendMessage`).

## F. Kết quả xử lý

| Ngày | Việc | PR / phát hành | Ghi chú |
| --- | --- | --- | --- |
| 02/12/2026 | A: nút Dán + Xoá + đếm ký tự (`message_input_dialog.dart`), đọc bộ nhớ tạm chỉ khi bấm, chèn tại con trỏ/thay vùng chọn, giữ nguyên byte; test widget 10 ca | nhánh `feat/ls1-dan-van-ban-kham-pha-qr` | Không có giới hạn độ dài văn bản sẵn có nên không cắt |
| 02/12/2026 | B: `NetworkChangeDetector` (so card mạng 4 s, mọi nền tảng, gợi ý từ connectivity_plus, gom 1,5 s) => `NetworkChangedAction` bind lại multicast + bỏ thiết bị mạng con cũ + quét lại; nút Làm mới cùng luồng; nguyên nhân 10 trong `KHAM-PHA-THIET-BI.md`; `chan-doan-mang.sh/.ps1` kiểm nhóm 224.0.0.168 trên card hiện tại; test Rust bind lại 5 lần | cùng nhánh | Giả thuyết 1 (Windows nhánh rỗng) + 2 (socket gắn card cũ) xác nhận qua đọc mã; máy chủ HTTP nghe `0.0.0.0`/`::` - không cần bind lại. 👤 Tái hiện + thử thật trên thiết bị chưa làm |
| 02/12/2026 | LG4 (mục D): gỡ "Có gì mới" tự bật lúc mở app (3.8 điểm 1); không có nhắc đăng nhập/Pro/Ủng hộ/đánh giá tự hiện; app chưa dùng `tsudev_ui` | cùng nhánh | `TsuAccountTile` + `removeLegacyLocalKeys` khi nâng gói |
| 02/12/2026 | C: soạn thiết kế `docs/adr/0002-ls1-ket-noi-qr-cuc-bo.md` (lược đồ `lotus://connect`, tham số tuỳ chọn `qr` của `register`, mô hình đe doạ) | cùng nhánh | 👤 CHỜ chủ dự án duyệt trước khi viết mã C1/C2 |
