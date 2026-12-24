# Giao thức Lotus v2 - hợp đồng cho client trong hệ TsuMIND

> Đặc tả này viết từ mã thật của lõi Rust (`packages/core/src/`), nơi chạy cả khám phá thiết bị lẫn máy chủ HTTP của
> ứng dụng Lotus Share và CLI `lotus-share-cli`. Mẫu thông điệp: [`giao-thuc-mau/`](giao-thuc-mau/) - test
> `packages/core/tests/protocol_samples.rs` buộc mẫu khớp kiểu dữ liệu của lõi (đọc được và ghi lại y hệt).
> Hằng số mạng đối chiếu Dart/Rust ở `packages/core/tests/protocol_constants.rs`.
> Hiện chưa có client nào ngoài Lotus Share + CLI (TsuFiles bỏ kế hoạch làm client 19/11/2026 - phiếu
> `logs/handover/20261119-TC2_*`; ứng dụng khác muốn gửi tệp qua Lotus Share dùng hợp đồng
> [`MO-KEM-TEP.md`](MO-KEM-TEP.md)). Đặc tả giữ làm hợp đồng cho client tương lai trong hệ.

## 1. Cam kết ổn định

- Phiên bản giao thức hiện hành: **`2.2`** (trường `version`; hằng `PROTOCOL_VERSION_V2`). Đường dẫn `/api/lotus/v2/`.
- Trong v2 chỉ được **thêm** trường tùy chọn (bên nhận phải bỏ qua trường lạ) hoặc thêm endpoint. Đổi phá vỡ (đổi
  cổng, nhóm multicast, tên/kiểu trường bắt buộc, ý nghĩa mã trạng thái, cách tính vân tay) => tăng **`/api/lotus/v3/`**,
  nâng `toiThieu` ở `website/public/phien-ban-v2.json` và mở phiếu cho mọi client trong hệ (nếu có) TRƯỚC khi phát hành.
- `/api/lotus/v3/nonce`, `/api/lotus/v3/register` đang thử nghiệm, chưa thuộc hợp đồng - client ngoài KHÔNG dùng.
- `/api/lotus/v2/show` là nội bộ (chỉ nhận từ máy cục bộ để đưa cửa sổ lên trước) - không thuộc hợp đồng.

## 2. Hằng số mạng

| Hằng | Giá trị |
| --- | --- |
| Cổng mặc định (UDP khám phá + TCP máy chủ của Lotus Share) | `53420` |
| Nhóm multicast IPv4 | `224.0.0.168`, TTL 1 |
| Nhóm multicast IPv6 | `ff12::1075:5ea0` (link-local), hop limit 1 |
| Thời hạn mỗi yêu cầu `register` khi khám phá | 500 ms |
| Quét mạng con | /24 của từng card mạng, 50 máy song song, chỉ cổng của chính máy quét (53420) |

## 3. Khám phá thiết bị

### 3.1. Gói chào (UDP)

Mỗi lần "chào", thiết bị gửi **3 lượt** cách khởi điểm 100 ms, 500 ms rồi 2 s; mỗi lượt gửi một datagram JSON UTF-8
tới nhóm multicast (`224.0.0.168:53420`, và `[ff12::1075:5ea0]:53420` khi có IPv6) trên **từng** card mạng, kèm một
bản tới **địa chỉ broadcast có hướng** của mạng con (vd `192.168.1.255:53420`) cho mạng chặn multicast. Bên nhận lọc
trùng theo (vân tay, địa chỉ) trong một đợt và bỏ gói của chính mình theo vân tay.

Mẫu: [`giao-thuc-mau/multicast.json`](giao-thuc-mau/multicast.json).

| Trường | Kiểu | Bắt buộc | Ghi chú |
| --- | --- | --- | --- |
| `alias` | chuỗi | có | Tên hiển thị |
| `version` | chuỗi | có | `"2.2"` |
| `deviceModel` | chuỗi | không | Tự do, hiện cho người dùng (tên ứng dụng hoặc đời máy) |
| `deviceType` | chuỗi | không | `mobile` \| `desktop` \| `web` \| `headless` \| `server`; giá trị lạ được hiểu là `desktop` |
| `fingerprint` | chuỗi | có | HTTPS: vân tay chứng thư (mục 5.1); HTTP: chuỗi ngẫu nhiên định danh thiết bị |
| `port` | số | có | Cổng TCP máy chủ HTTP(S) của **chính thiết bị gửi** - được khác 53420 |
| `protocol` | chuỗi | có | `https` \| `http` |
| `download` | bool | không (mặc định `false`) | API tải xuống qua trình duyệt đang bật |
| `announce` | bool | có khi gửi | `true` = gói chào, mong được trả lời |

### 3.2. Trả lời gói chào

Thiết bị nhận gói `announce: true` (và đang bật máy chủ) trả lời bằng **HTTP** `POST /api/lotus/v2/register` tới
`protocol://<IP nguồn của gói>:<port trong gói>` (IPv6 link-local kèm `%scope`), body là thông tin của mình (mục 4.1).
Với `https`, bên trả lời **ghim** vân tay đã chào: chứng thư máy chủ khác vân tay => không gửi. Không có trả lời bằng
multicast. Bên được trả lời thêm thiết bị đó vào danh sách từ chính yêu cầu `register` này.

### 3.3. Quét mạng con

Khi người dùng làm mới, ngoài việc chào, thiết bị gửi `POST register` tới mọi địa chỉ /24 ở **cổng 53420**. Hệ quả cho
client dùng cổng máy chủ khác 53420: chỉ được tìm thấy qua gói chào (mục 3.1) - hãy chào khi mở ứng dụng và
khi người dùng làm mới; quét mạng con của bên đó vẫn tìm thấy Lotus Share ở 53420.

## 4. API HTTP (`/api/lotus/v2/`)

Body và phản hồi là JSON UTF-8 (trừ `upload`). Lỗi trả `{"message": "..."}` ([mẫu](giao-thuc-mau/error-response.json)).
Đường dẫn khác => `404` không body.

### 4.1. `POST register` - đăng ký / trả lời gói chào

Body: [`register-request.json`](giao-thuc-mau/register-request.json) (các trường như mục 3.1, không có `announce`).
Phản hồi `200`: [`register-response.json`](giao-thuc-mau/register-response.json) (không có `port`, `protocol`).
Qua HTTPS, `fingerprint` trong body phải bằng vân tay chứng thư client của bắt tay TLS (so không phân biệt hoa thường);
lệch **hoặc không gửi chứng thư client** (chỉ xảy ra khi đang chia sẻ qua trình duyệt) => vẫn `200` nhưng **bị bỏ qua**
(không thêm vào danh sách thiết bị). Qua HTTP thường, đăng ký khai `protocol: "https"` cũng bị bỏ qua.

Giới hạn thân yêu cầu: `register` (và `v3/*`) 64 KiB, `prepare-upload` 16 MiB; vượt => `413`.

### 4.2. `GET info`

Phản hồi `200`: [`info-response.json`](giao-thuc-mau/info-response.json). Dùng để thăm dò một địa chỉ, không đăng ký.

### 4.3. `POST prepare-upload[?pin=<PIN>]` - xin gửi tệp

Body: [`prepare-upload-request.json`](giao-thuc-mau/prepare-upload-request.json): `info` (như 4.1) + `files` (khóa =
`id` của tệp). Mỗi tệp: `id`, `fileName`, `size` (byte), `fileType` (MIME), tùy chọn `sha256` (hex của nội dung - bên
nhận kiểm, lệch => `422` ở bước upload), `preview` (văn bản xem trước), `metadata.modified`/`metadata.accessed`
(ISO 8601). Một tệp văn bản duy nhất có `preview` là **tin nhắn**; `preview` quá 64.000 byte UTF-8 thì bên nhận coi như
tệp thường (tải nội dung qua `upload`), bên gửi không nên nhúng. Tên tệp được chuẩn hóa NFC.

Yêu cầu **treo** đến khi người dùng bên nhận quyết định (không có thời hạn phía máy chủ).

| Mã | Nghĩa |
| --- | --- |
| `200` | Chấp nhận - [`prepare-upload-response.json`](giao-thuc-mau/prepare-upload-response.json): `sessionId` + token cho từng tệp ĐƯỢC NHẬN (có thể ít hơn số tệp gửi) |
| `204` | Chấp nhận nhưng không nhận tệp nào - không có phiên |
| `400` | `files` rỗng / JSON sai |
| `401` | Bên nhận đặt PIN mà thiếu hoặc sai `pin` |
| `403` | Người dùng từ chối (`"Rejected"`) hoặc bên gửi tự hủy khi đang chờ |
| `409` | Đang có phiên khác (`"Blocked by another session"`) - mỗi máy nhận một phiên tại một thời điểm |
| `429` | Sai PIN quá 3 lần (đếm theo địa chỉ; IPv6 theo /64) |

### 4.4. `POST upload?sessionId=&fileId=&token=` - gửi nội dung một tệp

Body là **byte thô** của tệp (không multipart). Mỗi tệp một yêu cầu, gửi song song được. Chỉ chấp nhận từ đúng địa
chỉ IP đã `prepare-upload`.

| Mã | Nghĩa |
| --- | --- |
| `200` | Đã lưu |
| `400` | Thiếu tham số |
| `403` | Sai phiên / token / IP, hoặc tệp không còn ở trạng thái chờ |
| `422` | `sha256` khai ở 4.3 không khớp nội dung |
| `500` | Lỗi ghi đĩa phía nhận |

### 4.5. `POST cancel[?sessionId=]` - hủy

Bên gửi hủy phiên (hoặc yêu cầu `prepare-upload` đang chờ - khi đó có thể bỏ `sessionId`). Chỉ nhận từ đúng IP bên
gửi. Luôn trả `200` không body (cả khi không có phiên khớp - thiết bị nhận khi đó chỉ báo cho ứng dụng biết bên kia
đã hủy); idempotent, gọi lại không sao.

### 4.6. `POST prepare-download`, `GET download` - chia sẻ qua trình duyệt

Phục vụ trang web "Chia sẻ qua liên kết" cho trình duyệt; client ứng dụng không cần dùng. Ngoài phạm vi hợp đồng.

## 5. Bảo mật

### 5.1. TLS hai chiều (mặc định `https`)

- Mỗi thiết bị tự sinh **chứng thư X.509 tự ký** (Lotus Share: RSA 2048) và giữ cố định.
- **Vân tay** = SHA-256 của chứng thư dạng **DER**, viết **hex chữ HOA**, không dấu phân cách (64 ký tự) - hàm
  `fingerprint_from_cert_der`.
- Máy chủ Lotus Share **bắt buộc chứng thư client** (mTLS) khi không bật chia sẻ qua trình duyệt; chấp nhận mọi chứng
  thư tự ký còn hạn và chữ ký hợp lệ (không cần CA). Client ngoài PHẢI gửi chứng thư của mình và khai đúng vân tay đó ở
  trường `fingerprint`.
- Client phải **ghim** vân tay máy chủ đã biết từ gói chào/`register`, bỏ qua tên máy (thiết bị gọi nhau bằng IP) -
  xem `packages/core/tests/v2_tls_pinning.rs` (chứng thư lạ bị từ chối).
- TLS 1.2/1.3. Từ bản có ADR-0005, Lotus Share đề xuất nhóm trao đổi khoá hậu lượng tử lai `X25519MLKEM768` trước, vẫn nhận
  X25519/secp256r1 cổ điển: client khác KHÔNG bắt buộc hỗ trợ (ClientHello của Lotus Share gửi sẵn cả key share X25519, máy chủ chỉ có
  X25519 chọn luôn - không thêm vòng bắt tay), nhưng nên bật nếu thư viện TLS có. Chiều ngược lại, từ rustls 0.23.49 máy chủ Lotus Share
  chọn nhóm theo mức bảo mật (hậu lượng tử, rồi P-384, rồi X25519/P-256): client không có `X25519MLKEM768` mà khai P-384 nhưng không
  gửi key share P-384 sẽ nhận HelloRetryRequest (thêm một vòng, vẫn nối được) - client PHẢI xử lý được HRR như chuẩn TLS 1.3.
- Không có lớp mã hóa nào ngoài TLS. "Mã hóa đầu-cuối" nghĩa là kênh TLS đi **thẳng** giữa hai thiết bị trong mạng
  nội bộ, không qua máy chủ trung gian; vân tay ghim là thứ chống người đứng giữa.

### 5.2. Chế độ `http`

Người dùng có thể tắt mã hóa trong Cài đặt; khi đó máy chủ chạy HTTP thường, `fingerprint` là chuỗi ngẫu nhiên. Hai
bên phải cùng chế độ. Client ngoài NÊN dùng `https`.

Vân tay đã xác nhận qua HTTPS gắn với chứng thư: Lotus Share bỏ qua mọi lời khai cùng vân tay qua HTTP thường cho tới khi
khởi động lại, và khi đang bật mã hóa thì không gửi tệp qua HTTP tới thiết bị yêu thích / đã ghép đôi.

### 5.3. Chấp nhận client khác trong hệ

Không có danh sách trắng: mọi thiết bị nói đúng giao thức (vd `deviceModel: "iPhone"`, `deviceType: "mobile"`) được
hiển thị và **bên nhận Lotus Share hỏi người dùng** trước khi nhận tệp, trừ khi chính người dùng đó bật "tự nhận"
(cho mọi thiết bị, hoặc chỉ thiết bị yêu thích - khi đó tin bằng vân tay chứng thư client đã xác minh qua mTLS, không
tin trường `fingerprint` tự khai).

### 5.4. Bảng thuật toán (NN1b, `LANGUAGE_SELECTION.md` 5.2 quy tắc 6)

Phiên bản giao thức nằm ở đường dẫn (`/api/lotus/v2/`) và trường `version` của DTO (`PROTOCOL_VERSION_V2` = `"2.2"`). Thuật toán dưới đây là một
phần hợp đồng v2: đổi bất kỳ dòng nào làm client cũ không ghim/kiểm được nữa => `/api/lotus/v3/` (mục 1).

| Thành phần | Thuật toán (tên chuẩn) | Nguồn trong mã |
| --- | --- | --- |
| Khoá thiết bị | RSA 2048 bit, khoá riêng PKCS#8 | `packages/core/src/crypto/cert.rs` `generate_self_signed` |
| Chữ ký chứng thư tự ký | `sha256WithRSAEncryption` (PKCS#1 v1.5 + SHA-256), X.509 v3, `CN=Lotus Share`, không SAN | như trên (rcgen 0.14) |
| Vân tay thiết bị | SHA-256 trên chứng thư DER, hex chữ HOA 64 ký tự | `fingerprint_from_cert_der` |
| Kênh truyền | TLS 1.3 và TLS 1.2, bộ mã mặc định của rustls 0.23 + nhà cung cấp `aws-lc-rs` (ADR-0005): trao đổi khoá theo thứ tự ưu tiên `X25519MLKEM768` (lai hậu lượng tử), X25519, P-256, P-384 (danh sách ghim ở `http/mod.rs` `tls_provider`, có test khoá) - thêm nhóm hậu lượng tử là thay đổi tương thích ngược, không cần `/v3` + AEAD (AES-128/256-GCM, ChaCha20-Poly1305); mTLS bắt buộc khi tắt chia sẻ qua trình duyệt (mục 5.1). Chế độ `http` (mục 5.2): không TLS, `fingerprint` là chuỗi ngẫu nhiên | `http/server/mod.rs` `create_tls_config`, `http/client/mod.rs` |
| Kiểm nội dung tệp (tuỳ chọn) | SHA-256, hex (bên nhận so không phân biệt hoa thường), trường `sha256` ở 4.3 | `crypto/hash.rs` |
| Mã phiên/tệp (`sessionId`, `token`) | UUID v4 (122 bit ngẫu nhiên từ CSPRNG hệ điều hành) | `http/server/v2.rs` |

Định dạng/giao thức MỚI trong hệ (vd. mã QR `lotus://connect`, ADR-0002) PHẢI mang số phiên bản (`v=`) và tên thuật
toán ngay trong dữ liệu, không ngầm định theo bảng này.

## 6. Hai ứng dụng trên cùng một máy

- Socket UDP khám phá của lõi mở `SO_REUSEADDR` (Linux/macOS thêm `SO_REUSEPORT`), bind `0.0.0.0:53420` /
  `[::]:53420` (chỉ IPv6) rồi tham gia nhóm; multicast loopback bật => hai ứng dụng trên cùng máy nhận gói chào của
  nhau (`packages/core/src/multicast/socket.rs`).
- Đã kiểm thật 19/11/2026 (Linux): `lotus-share-cli` đang chạy, một tiến trình thứ hai bind UDP 53420 với
  `SO_REUSEADDR`+`SO_REUSEPORT`, tham gia `224.0.0.168` => bind được và nhận gói chào của CLI.
- Yêu cầu với ứng dụng còn lại: cũng phải đặt `SO_REUSEADDR` (Linux/macOS thêm `SO_REUSEPORT`) TRƯỚC khi bind; ứng dụng
  nào bind độc quyền (Windows `SO_EXCLUSIVEADDRUSE`) sẽ chặn bên kia. Chỉ nhận multicast/broadcast trên 53420 - datagram
  unicast tới 53420 có thể chỉ tới một socket (Linux chia tải theo `SO_REUSEPORT`); giao thức không dùng UDP unicast.
- **TCP 53420 là của Lotus Share**: ứng dụng khác dùng cổng máy chủ riêng và khai trong trường `port`.
