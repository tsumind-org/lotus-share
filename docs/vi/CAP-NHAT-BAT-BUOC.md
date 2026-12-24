# Bắt buộc cập nhật - cơ chế và quy trình

> Có từ Lotus Share 2.0.0 (build 65), 12/11/2026. Mã: `app/lib/util/update_check.dart`,
> `app/lib/widget/dialogs/update_dialog.dart`; dữ liệu: `website/public/phien-ban-v2.json` (bản cũ: `phien-ban.json`, mục 1.1).

## 1. Cơ chế

1. Mở ứng dụng (sau khi máy chủ nhận tệp khởi động), ứng dụng tải `https://lotus.tsumind.com/phien-ban-v2.json` ở nền
   (quá giờ 8 giây, không theo chuyển hướng, tối đa 16 KB):

   ```json
   { "schema": 1, "phienBan": "26.11.1901", "moiNhat": 26111901, "toiThieu": 65, "ganDay": [26111901, 26111801, 65] }
   ```

   `ganDay` (tuỳ chọn, từ CN2): số build các bản đã phát hành tải được, giảm dần, `[0]` = `moiNhat`, tối đa 10 - dùng
   đếm số bản chậm cho **huy hiệu bản cũ** (APP_INTEGRITY.md 2.6): chậm 1 bản ⇒ chấm than vàng, >= 2 ⇒ đỏ, thiếu
   `ganDay` mà đang cũ ⇒ vàng. Huy hiệu hiện ở góc logo (Cài đặt, Giới thiệu) và trên Windows ở biểu tượng khay + nút
   thanh tác vụ (`app/lib/util/native/update_badge.dart`). Bản cũ không biết trường này thì bỏ qua. Chỉ đưa vào `ganDay`
   bản tải được trên MỌI nền tảng (danh sách dùng chung, khác `recent` theo nền tảng của bản kê chung).

   Tên miền (phiếu `20261201-TMD1`, nguồn `ten-mien.json`): bản sau 26.11.1901 (ứng dụng và CLI) chỉ đọc host mới;
   **bản 26.11.1901 trở về trước chỉ biết host cũ** (`trangSanPhamCu`).
   Vì thế `/phien-ban.json`, `/tai-ve/`, `/tai/*` của host cũ nằm trong danh sách miễn trừ 301 và
   `website/wrangler.jsonc` luôn khai cả hai host - gỡ host cũ là bản đã cài mất cơ chế bắt buộc cập nhật.

2. So **số build** của ứng dụng (phần sau `+` trong `app/pubspec.yaml`) với tệp:
   - nhỏ hơn `toiThieu`: dừng máy chủ nhận tệp, hiện hộp thoại **không đóng được** "Cần cập nhật Lotus Share" với nút
     *Tải bản mới* (mở `https://lotus.tsumind.com/tai-ve/`) và *Thoát* (iOS không có nút Thoát theo quy định Apple);
   - nhỏ hơn `moiNhat` (từ bản sau 26.11.1901, APP_INTEGRITY I2): khoá ngay bằng cùng modal, không có *Để sau*; vẫn có *Xuất dữ liệu*.
     Mức này không lưu: mở lại khi không có Internet thì không khoá. Bản 26.11.1901 trở về trước chỉ hiện hộp thoại bỏ qua được.
3. `toiThieu` lớn nhất từng thấy được lưu (`ls_update_min_build`, chỉ tăng): lần mở sau **không có Internet** vẫn bị
   chặn. Không tải được tệp và chưa từng thấy mức tối thiểu: ứng dụng chạy bình thường (ứng dụng mạng nội bộ, thường
   dùng khi không có Internet).
4. An toàn: địa chỉ tệp và liên kết tải về **cố định trong ứng dụng**; nội dung tệp chỉ là số. Kẻ chiếm được tên miền
   chỉ có thể chặn ứng dụng (từ chối dịch vụ), không dẫn người dùng tới tệp cài độc hại. Tệp sai khuôn bị bỏ qua.

### 1.1. Hai tệp phiên bản (từ 24/12/2026)

| Tệp | Ai đọc | Số build |
| --- | --- | --- |
| `phien-ban-v2.json` | Ứng dụng + CLI phát hành sau 26.11.1901 | 8 chữ số (`26122501`) |
| `phien-ban.json` | Bản 26.11.1901 trở về trước, không đổi được | Bản mới hơn 26111901: nhân 10 (`261225010`) |

APK tách ABI 26.11.1901 mang versionCode 9 chữ số (`261119013`) và mã cũ so thẳng số đó, nên không bao giờ thấy `26122501` là mới hơn. Số nhân
10 lớn hơn mọi số đã cài (cả 8 lẫn 9 chữ số) nên mọi bản cũ đều hiện hộp thoại. Bản cũ lưu `toiThieu` nhân 10 vào máy; bản mới cài đè đọc qua
`releaseBuild` nên không tự khoá. `website/scripts/check-dist.mjs` chặn hai tệp lệch nhau. Bản cũ chỉ mở trang Tải về, người dùng tự cài.
Giới hạn: `toiThieu` = 26111901 không ép được APK tách ABI 26.11.1801 (`261118011`), nó chỉ thấy "có bản mới"; muốn khoá mọi bản cũ thì đặt cao
hơn 26111901.

## 2. Khi nào nâng `toiThieu`

- Đổi giao thức mạng (cổng, nhóm multicast, đường dẫn API, định dạng gói tin) - bản cũ không còn thấy bản mới.
- Lỗ hổng bảo mật nghiêm trọng ở bản cũ.
- Không nâng chỉ vì có tính năng mới: `moiNhat` đã khoá bản cũ khi có Internet; `toiThieu` khoá cả khi ngoại tuyến.

## 3. Quy trình khi phát hành

1. Tăng số build trong `app/pubspec.yaml` (mỗi bản phát hành một số mới, không dùng lại).
2. Gắn nhãn, chờ bản phát hành Publish xong (`docs/vi/PHAT-HANH.md`).
3. Sửa `website/public/phien-ban-v2.json`: `phienBan` + `moiNhat` = bản vừa phát hành, thêm số build đó vào ĐẦU `ganDay`
   (bỏ mục thứ 11); nâng `toiThieu` nếu cần (mục 2, cần chủ dự án duyệt). Build website kiểm `toiThieu <= moiNhat <=
   số build pubspec` và khuôn `ganDay`. Sửa `phien-ban.json` theo: cùng `phienBan`, `moiNhat` (và `toiThieu` khi > 26111901) nhân 10.
4. Deploy website **sau** khi bản phát hành đã công khai và Scoop + `pkg.tsumind.com` đã có bản mới -
   `moiNhat` khoá mọi bản cũ ngay, nâng sớm là khoá người dùng khi kênh của họ chưa có bản để cài.

## 4. Giới hạn

- Modal khoá bị đóng bởi điều hướng (chọn tệp xong, gửi xong) thì hiện lại (`persistent_dialog.dart`). Khoá lúc mở app nên lượt NHẬN vừa bắt đầu
  trong vài giây đầu bị cắt, lượt gửi chạy nốt; làm kiểm định kỳ thì phải chờ truyền xong. Khởi động ẩn (`--hidden`): máy ngừng nhận tệp
  khi modal còn nằm ở cửa sổ ẩn, chỉ thấy huy hiệu ở khay.
- Ứng dụng chỉ kiểm lúc mở, không kiểm lại sau >= 30 phút hay mỗi 6 giờ (APP_INTEGRITY.md 2.2) và không đệm tệp: tiến trình
  chạy lâu trong khay không thấy huy hiệu của bản ra sau lúc mở. Bị khoá theo mức tối thiểu đã lưu (ngoại tuyến) ⇒ huy
  hiệu luôn vàng (không biết chậm mấy bản). Đổi tương phản cao lúc đang chạy: khay/thanh tác vụ đổi khi cửa sổ hiện lại
  từ khay. Bổ sung kiểm định kỳ cùng bản kê chung (XD-0067).

- Bản phát hành trước 2.0.0 (`1.18.2-lotus.2` đến `.5`) **không có** cơ chế này nên không thể hiện hộp thoại. Từ 2.0
  các bản đó cũng không thấy thiết bị chạy 2.x (giao thức riêng); trang Tải về và mục "Không thấy thiết bị?" hướng
  dẫn cập nhật.
- CLI `lotus-share-cli` kiểm cùng tệp lúc khởi động (`cli/src/update_check.rs`, thời hạn 3 giây, không theo chuyển
  hướng, đọc tối đa 16 KiB): dưới `toiThieu` thì báo lỗi và thoát mã khác 0; dưới `moiNhat` thì in một dòng nhắc rồi
  chạy tiếp; mất mạng hay tệp sai định dạng thì chạy bình thường. Số build lấy từ `app/pubspec.yaml` lúc build. Bỏ
  kiểm (máy không có Internet, kịch bản tự động): `--khong-kiem-cap-nhat` hoặc `LOTUS_SHARE_KHONG_KIEM_CAP_NHAT=1`.
- `lotus-share-cli update` (có từ bản kế sau 26.11.1901, `cli/src/self_update.rs`, ADR-0004 mục 2.7): đọc cùng tệp, tải gói của đúng nền
  tảng, kiểm chữ ký mô tả gói + SHA-256 + không hạ cấp (lõi `packages/core/src/update/`) rồi thay tệp đang chạy; lỗi hay huỷ (Ctrl+C) giữ
  nguyên bản cũ. Lệnh chạy được cả khi bản đang dùng dưới `toiThieu`. Bản cài qua Scoop chỉ in lệnh `scoop update`.
