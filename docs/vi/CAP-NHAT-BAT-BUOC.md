# Bắt buộc cập nhật - cơ chế và quy trình

> Mã: `packages/core/src/update/versions.rs` (tải + kiểm bản kê), `app/lib/util/update_gate.dart` (lúc nào kiểm, lúc nào khoá),
> `app/lib/widget/dialogs/update_dialog.dart` (modal). Ứng dụng 26.12.2502 và CLI đọc tệp cũ: mục 1.1.

## 1. Cơ chế (ứng dụng phát hành sau 26.12.2502)

1. Nguồn duy nhất là bản kê phiên bản chung của hệ, có chữ ký Ed25519: `https://tsumind.com/.well-known/tsudev/versions.json` + `.sig`. <!-- TMNC-EXCEPTION: XD-0062, đường bản kê vĩnh viễn -->
   Địa chỉ và khoá công khai (`tsu-versions-2026b`, `data/versions/jwks.json`) ghim trong lõi Rust. Không theo chuyển hướng, mỗi lượt tối đa
   5 giây, tối đa 128 KB.
2. Bản kê bị bỏ khi: chữ ký sai, `kid` lạ, hết hạn, hiệu lực dài hơn 7 ngày, hoặc ký TRƯỚC bản đã lưu (chống phát lại). Bị bỏ, mất mạng hay thiếu
   mục của kênh đều là "không biết" ⇒ không khoá ai.
3. So phiên bản đang chạy với `latest` của kênh: cài qua Scoop đọc `scoop`, mọi cách cài khác đọc `github`. Có `platforms.<hệ điều hành>` thì chỉ
   đọc mục đó. Có bản mới hơn ⇒ dừng máy chủ nhận tệp (không trang nào bật lại được) và hiện modal không đóng được. Không còn mức tối thiểu riêng.
4. Lúc kiểm: mở ứng dụng, quay lại sau ít nhất 30 phút ở nền, và mỗi 6 giờ khi đang chạy. Tải bản kê hỏng thì thử lại sau
   15 phút. Đang gửi hoặc nhận tệp thì chờ truyền xong rồi mới khoá: không nhận phiên mới, và phiên đứng yên 5 phút thì không chờ nữa.
5. Bản kê hợp lệ gần nhất được lưu trong cài đặt (`ls_version_manifest`) và kiểm lại chữ ký + hạn mỗi lần đọc. Lần mở sau, bản đã lưu cho biết có bản mới
   thì khoá ngay, không chờ mạng; bản kê mới vẫn được tải ở nền để sửa phiên bản đích trong modal và dùng cho lần mở sau. Ngoại tuyến quá hạn bản kê (tối đa 7 ngày) thì mở khoá: không còn bằng chứng còn hạn.
6. Số bản chậm đếm từ `recent` ⇒ huy hiệu (APP_INTEGRITY.md 2.6): 1 bản vàng, từ 2 bản đỏ, thiếu `recent` thì vàng.
7. Bản kê chỉ nói "có bản mới". Tệp được cài do mô tả gói ký bằng khoá khác quyết định (ADR-0004 mục 2.3); trang tải về cố định trong ứng dụng.

### 1.1. Hai tệp phiên bản cũ (từ 24/12/2026)

Ứng dụng tới 26.12.2502 và CLI đọc tệp chưa ký ở website, so **số build** (phần sau `+` trong `app/pubspec.yaml`): dưới `toiThieu` thì khoá cả khi
ngoại tuyến (lưu `ls_update_min_build`), dưới `moiNhat` thì 26.12.2502 khoá, bản cũ hơn nhắc bằng hộp thoại bỏ qua được. `ganDay` (tuỳ chọn): số build
các bản gần đây, giảm dần, `[0]` = `moiNhat`, tối đa 10. Tên miền (phiếu `20261201-TMD1`, nguồn `ten-mien.json`): bản 26.11.1901 trở về trước chỉ
biết host cũ (`trangSanPhamCu`), nên `/phien-ban.json`, `/tai-ve/`, `/tai/*` của host cũ miễn trừ 301 và `website/wrangler.jsonc` luôn khai cả hai host.

| Tệp | Ai đọc | Số build |
| --- | --- | --- |
| `phien-ban-v2.json` | Ứng dụng 26.12.2502 + mọi CLI sau 26.11.1901 | 8 chữ số (`26122501`) |
| `phien-ban.json` | Bản 26.11.1901 trở về trước, không đổi được | Bản mới hơn 26111901: nhân 10 (`261225010`) |

APK tách ABI 26.11.1901 mang versionCode 9 chữ số (`261119013`) và mã cũ so thẳng số đó, nên không bao giờ thấy `26122501` là mới hơn. Số nhân
10 lớn hơn mọi số đã cài (cả 8 lẫn 9 chữ số) nên mọi bản cũ đều hiện hộp thoại. Bản cũ lưu `toiThieu` nhân 10 vào máy; bản mới cài đè (26.12.2502) đọc qua
`releaseBuild` nên không tự khoá; ứng dụng mới hơn không đọc mức này. `website/scripts/check-dist.mjs` chặn hai tệp lệch nhau. Bản cũ chỉ mở trang Tải về, người dùng tự cài.
Giới hạn: `toiThieu` = 26111901 không ép được APK tách ABI 26.11.1801 (`261118011`), nó chỉ thấy "có bản mới"; muốn khoá mọi bản cũ thì đặt cao
hơn 26111901.

## 2. Khi nào nâng `toiThieu`

Chỉ tác động ứng dụng tới 26.12.2502 và CLI. Ứng dụng mới hơn khoá theo mọi bản mới trong bản kê chung.

- Đổi giao thức mạng (cổng, nhóm multicast, đường dẫn API, định dạng gói tin) - bản cũ không còn thấy bản mới.
- Lỗ hổng bảo mật nghiêm trọng ở bản cũ.
- Không nâng chỉ vì có tính năng mới: `moiNhat` đã khoá bản cũ khi có Internet; `toiThieu` khoá cả khi ngoại tuyến.

## 3. Quy trình khi phát hành

1. Tăng số build trong `app/pubspec.yaml` (mỗi bản phát hành một số mới, không dùng lại).
2. Gắn nhãn, chờ bản phát hành Publish xong (`docs/vi/PHAT-HANH.md`).
   **Ngay sau Publish**, chạy tay workflow Website deploy trên `main` (`gh workflow run website-deploy.yml --ref main`), CHƯA sửa hai tệp phiên bản:
   ứng dụng sau 26.12.2502 đã bị khoá theo bản kê chung, còn trang Tải về lấy bản mới nhất lúc dựng website; không dựng lại thì
   người dùng AppImage, tar.gz, ZIP bị khoá mà trang vẫn đưa bản cũ.
   **Từ 26.12.3102: bỏ qua bước 3 và 4, GIỮ hai tệp phiên bản ở 26.12.2701** cho tới khi 26.12.2502 gần như không còn (PLAN TM7b).
3. Sửa `website/public/phien-ban-v2.json`: `phienBan` + `moiNhat` = bản vừa phát hành, thêm số build đó vào ĐẦU `ganDay`
   (bỏ mục thứ 11); nâng `toiThieu` nếu cần (mục 2, cần chủ dự án duyệt). Build website kiểm `toiThieu <= moiNhat <=
   số build pubspec` và khuôn `ganDay`. Sửa `phien-ban.json` theo: cùng `phienBan`, `moiNhat` (và `toiThieu` khi > 26111901) nhân 10.
4. Gộp hai tệp phiên bản (website tự deploy) **sau** khi bản phát hành đã công khai và Scoop + `pkg.tsumind.com` đã có bản mới -
   `moiNhat` khoá mọi bản cũ ngay, nâng sớm là khoá người dùng khi kênh của họ chưa có bản để cài.
5. Bản kê chung do `kenh-phat-hanh.yml` tự nâng: `github` ngay khi bấm Publish, `scoop` khi bucket đã có bản. Từ lúc đó ứng dụng sau 26.12.2502 bị
   khoá, nên chỉ bấm Publish khi tệp trong bản nháp đã thử xong.

## 4. Giới hạn

- Modal khoá bị đóng bởi điều hướng (chọn tệp xong, gửi xong) thì hiện lại (`persistent_dialog.dart`). Khởi động ẩn (`--hidden`): máy ngừng nhận tệp
  khi modal còn nằm ở cửa sổ ẩn, chỉ thấy huy hiệu ở khay.
- Khoá dừng cả việc chạy ngoài lớp phủ (`app/lib/util/app_lock.dart`, APP_INTEGRITY.md 2.2.1): huỷ phiên gửi/nhận còn dở, đóng cổng nhận tệp, dừng
  hẳn khám phá thiết bị, bỏ qua chia sẻ từ ứng dụng khác, kéo thả, dán, mở kèm tệp và kết quả bộ chọn tệp mở từ trước. Lượt quét mạng con đang chạy
  dở thì chạy nốt vài giây. Khoá đứng tới khi mở lại ứng dụng. Lối vào mới phải hỏi `appLockProvider`.
- Khoá khi đang chạy cắt ngang lượt trình duyệt tải tệp qua liên kết chia sẻ: lõi chưa báo khi nào lượt tải web kết thúc nên chưa chờ được.
- Cài qua APT/RPM hoặc `scoop install -g` cũng theo mục `github`, nên có thể bị khoá trước khi kho gói của họ có bản mới; lúc đó tải ở trang Tải về.
- Không phân biệt được bản thử `-beta.N` với bản chính thức cùng số: gói thử mang cùng phiên bản trong `pubspec.yaml`.
- Đổi tương phản cao lúc đang chạy: khay/thanh tác vụ đổi khi cửa sổ hiện lại từ khay.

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
