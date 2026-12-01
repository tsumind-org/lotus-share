# ADR-0002: LS1-C - kết nối bằng mã QR khi khác mạng / không có mạng chung (chỉ cục bộ)

- **Trạng thái**: ĐỀ XUẤT - chờ chủ dự án duyệt (chạm giao thức, AGENTS.md B.3 + B.5). Chưa có mã.
- **Bối cảnh**: phiếu `logs/handover/20261126-LS1_*.md` mục C; chuẩn `PRODUCT_POLICY.md` 3.8 + 7.1 (0 byte ra internet),
  `LOCAL_SYNC.md` (ghép đôi QR, so mã), `SECURITY_BASELINE.md`.
- **Liên quan**: `docs/GIAO-THUC-LOTUS-V2.md` mục 4.1 (`register`), 5.1 (ghim vân tay); `docs/vi/KHAM-PHA-THIET-BI.md`.

## 1. Nói thật với người dùng

Hai máy ở hai mạng không nối với nhau thì không gói nào đi được nếu không có **đường cục bộ chung**. QR làm hai việc:
(1) bỏ qua bước khám phá - đưa thẳng địa chỉ + vân tay để kết nối ngay khi có đường (multicast bị chặn, cách ly một
phần, khác dải nhưng có định tuyến); (2) dựng đường chung khi chưa có (điểm phát Wi-Fi cục bộ của một máy). Không máy
chủ chuyển tiếp, không internet.

## 2. Quyết định đề xuất

### 2.1. Nội dung QR (C1, tương thích ngược trong `/api/lotus/v2/`, KHÔNG nâng `toiThieu`)

```text
lotus://connect?v=1&a=192.168.1.5:53420,10.0.0.7:53420&s=https&fp=<64 hex HOA>&n=<bí danh, mã URL>&t=<mã một lần>
```

| Trường | Ý nghĩa |
| --- | --- |
| `v` | Phiên bản lược đồ QR (khác 1 ⇒ từ chối, báo "cập nhật ứng dụng") |
| `a` | Tối đa 4 cặp `IP:cổng` của máy hiện mã, xếp hạng như `rankIpAddresses` (IPv6 trong `[]`) |
| `s` | `https` hoặc `http` |
| `fp` | Vân tay chứng thư TLS (mục 5.1) - bên quét **ghim**, lệch ⇒ từ chối |
| `n` | Bí danh, chỉ để hiện cho người dùng xác nhận |
| `t` | Mã một lần: 128 bit CSPRNG, base64url, hạn **5 phút**, dùng **một lần**, chỉ giữ trong RAM |

QR thêm điểm phát (C2) ghép trước chuỗi chuẩn Wi-Fi: hai mã trên cùng màn (mã Wi-Fi `WIFI:T:WPA;S:<ssid>;P:<mk>;;` cho
camera hệ điều hành + mã `lotus://connect`), hoặc một mã `lotus://connect?...&ws=<ssid>&wp=<mk>` khi app quét.

### 2.2. Luồng (C1)

1. Màn Nhận: nút **Hiện mã QR** (phản hồi cú bấm) sinh `t`, hiện QR + bí danh + đồng hồ hết hạn; đóng màn ⇒ huỷ `t`.
2. Màn Gửi: nút **Quét mã QR** - xin quyền camera **khi bấm** (3.8); desktop không camera ⇒ dán chuỗi `lotus://` /
   nhập tay như `address_input_dialog.dart`.
3. Bên quét thử lần lượt từng `a` (song song, hạn 2 giây mỗi địa chỉ) bằng `POST register?qr=<t>` qua TLS **ghim `fp`**.
   Địa chỉ đầu tiên trả lời đúng vân tay thắng ⇒ thêm vào danh sách thiết bị.
4. Bên hiện mã: `register` có `qr` hợp lệ ⇒ đánh dấu mã đã dùng, hiện "**<bí danh>** đã kết nối qua mã QR" (người dùng
   xác nhận bằng mắt), thêm thiết bị bên quét vào danh sách. `qr` sai/hết hạn/đã dùng ⇒ `register` vẫn `200` như cũ
   (không lộ trạng thái mã) nhưng không hiện xác nhận QR.
5. Mã một lần **không cấp thêm quyền nào**: nhận tệp vẫn qua `prepare-upload` (PIN, chấp nhận thủ công) như mục 4.3.

Thay đổi giao thức duy nhất: tham số tuỳ chọn `qr` của `register` (máy cũ bỏ qua tham số lạ ⇒ tương thích). Sửa
`docs/GIAO-THUC-LOTUS-V2.md` 4.1 + mẫu `docs/giao-thuc-mau/` CÙNG PR; báo phiếu cho tsufiles (TsuFiles chỉ cần đọc QR
nếu muốn quét).

### 2.3. Điểm phát cục bộ (C2)

- Android 8+: `WifiManager.startLocalOnlyHotspot` (SSID + mật khẩu do hệ thống sinh, không chia sẻ internet). Máy quét
  Android 10+: `WifiNetworkSpecifier` (hệ điều hành hỏi người dùng); iOS: `NEHotspotConfiguration` khi có Apple
  Developer, trước đó hướng dẫn vào Wi-Fi tay.
- Windows: `NetworkOperatorTetheringManager` (Mobile Hotspot) - card không hỗ trợ ⇒ báo rõ, gợi ý bật điểm phát trên
  điện thoại.
- Tắt điểm phát khi xong/huỷ/đóng màn.

### 2.4. Không làm ở đợt này

Wi-Fi Direct (Android ↔ Android) và Bluetooth LE trao địa chỉ: phức tạp, mỗi nền tảng một API; xét lại sau khi C1/C2 thử thật.

## 3. Mô hình đe doạ

| Đe doạ | Chặn bằng |
| --- | --- |
| QR bị chụp lén, kẻ khác quét trước | Mã một lần + 5 phút; bên hiện mã thấy bí danh máy vừa kết nối; nhận tệp vẫn cần chấp nhận/PIN |
| Giả mạo máy nhận trong cùng mạng (ARP/DNS giả) | Ghim `fp` từ QR - TLS lệch vân tay ⇒ từ chối |
| Phát lại `register?qr=` | Mã đánh dấu đã dùng ngay lần đầu; không lưu ra đĩa |
| Điểm phát giả cùng SSID | Mật khẩu ngẫu nhiên do hệ điều hành sinh, nằm trong QR; dù vào nhầm mạng, `fp` vẫn chặn |
| Lộ dữ liệu ra internet | Không máy chủ nào tham gia; điểm phát cục bộ không có đường ra internet |

## 4. Hệ quả

- Tốt: kết nối được khi multicast hỏng/khác mạng; không đổi phá vỡ; 0 byte ra internet.
- Chi phí: thêm phụ thuộc quét QR (camera) + sinh QR; quyền camera; mã nền tảng cho điểm phát (Kotlin, C++/WinRT).
- Cần 👤: duyệt mục 2.1-2.2 (tham số `qr`, lược đồ `lotus://connect`); thử thật hai điện thoại không SIM/Wi-Fi, PC +
  điện thoại khác Wi-Fi.
