# ADR-0004: CN2 - cập nhật một chạm, mô tả gói ký Ed25519, cài theo người dùng ở `TsuMIND`

- **Trạng thái**: CHẤP NHẬN (09/12/2026, agent theo ủy quyền chủ dự án 09/12 "tự chọn giải pháp" + ADR-0018 bộ quy ước). Khoá updater do
  chủ dự án tạo (mục 6) - tới lúc đó app **fail closed** (chỉ Tải thủ công).
- **Phiếu**: `logs/handover/20261204_DP-0003.lotus-share_cap-nhat-mot-cham-vi-tri-cai-dat.md`, KN-0049; Phase CN2 (`docs/PLAN.md`).
- **Chuẩn**: `APP_INTEGRITY.md` v2.4.1 mục 2.2, 2.5, 2.7, 2.7.1, 8.1; `INSTALL_LOCATIONS.md` v1.1.1; `DISTRIBUTION_TRUST.md` mục 2 điểm 5;
  ADR-0008 bộ quy ước (mạng E1/E2). Mẫu đã chạy: tsutmylink ADR-0011 + `crates/tmylink-core/src/integrity/`.

## 1. Bối cảnh

Lotus Share đang báo bản mới bằng `phien-ban.json` (chưa ký, mục 2.5 "cơ chế riêng") và chỉ mở trang Tải về. Chủ dự án chốt 09/12/2026: có
bản mới ⇒ bấm **Cập nhật ngay** ⇒ app tự tải đúng bản cho hệ điều hành/kiến trúc, kiểm, cài, mở lại; chặn bản bị can thiệp; mọi thứ ở chỗ
mang tên `TsuMIND`. Hiện trạng: bộ cài Inno mặc định cài theo máy (`{autopf}`, UAC), cài đặt ở `%APPDATA%\Lotus Share`, APK Android ký khoá
TsuMIND (vân tay ghim ở `release-lotus.yml`), Release chưa có Authenticode.

**Giới hạn nói thật** (`APP_INTEGRITY.md` mục 0): mã nguồn mở, máy người dùng nằm ngoài tầm kiểm soát - không chặn "tuyệt đối" được bản
bị sửa tự chạy. Điều ADR này bảo đảm: (1) app chính thức chỉ cài gói có mô tả ký bằng khoá updater ghim trong app; (2) không hạ cấp;
(3) kẻ chiếm website/GitHub mà không có khoá updater không đưa được tệp lạ vào máy qua kênh cập nhật; (4) bản đã bị sửa (khoá ghim bị
thay) chỉ tự cập nhật được bằng gói của chính kẻ sửa - không bao giờ bằng tên Lotus Share chính thức trên kênh của ta.

## 2. Quyết định

### 2.1. Kiểm ở lõi Rust, dùng chung app + CLI

Mô-đun mới `packages/core/src/update/` (feature `update` = `crypto` + `reqwest`), `#![forbid(unsafe_code)]` như phần còn lại. Lộ ra Dart
qua `flutter_rust_bridge` (`packages/localsend_isolates/rust/src/api/update.rs`); CLI gọi thẳng. Dart chỉ làm giao diện + giao gói cho
trình cài của nền tảng; KHÔNG có đường Dart nào tự đọc mô tả gói hay tự tính băm để quyết định cài.

### 2.2. Nguồn `latest`

1. Bản kê toàn hệ có chữ ký `https://tsumind.com/.well-known/tsudev/versions.json` (+ `.sig`, khoá `tsu-versions-*` ghim như tsutmylink), <!-- TMNC-EXCEPTION: đường bản kê đang phục vụ, /.well-known/tsumind/ còn 404 -->
   sản phẩm `lotus-share`, kênh `github`, `platforms.<nền tảng>` (mục 2.1.1). Hôm nay bản kê chưa có mục `lotus-share` (đo 09/12/2026) -
   thêm mục là việc của Phase SEC3/INT1 + phiên website chính (phiếu `XD` khi tới đó).
2. Chưa có mục sản phẩm ⇒ chuyển tiếp: `phienBan` của `phien-ban.json` (đường cũ, mục 2.5). Tệp này chưa ký, nhưng nó chỉ quyết định "có
   bản mới không"; neo tin của việc CÀI là mô tả gói (2.3). Kẻ sửa `phien-ban.json` chỉ có thể (a) giấu bản mới - như mất mạng, hoặc
   (b) chỉ tới một phiên bản có mô tả gói ký thật và lớn hơn bản đang chạy = một bản chính thức mới hơn. Không ép cài được tệp lạ, không
   hạ cấp. Có mục trong bản kê ⇒ bỏ hẳn nguồn chuyển tiếp cho quyết định cập nhật.

### 2.3. Mô tả gói có chữ ký (2.7.1)

- Mỗi Release đính `lotus-share_<V>_update-<nền tảng>-<kiến trúc>.json` + `.sig`. Cặp hỗ trợ: `windows-x64`, `windows-arm64`,
  `android-arm64`, `android-armv7`, `android-x64`, `cli-windows-x64`, `cli-windows-arm64`, `cli-linux-x64`, `cli-linux-arm64` (CLI là
  sản phẩm riêng trong cùng Release nên `platform` mang tiền tố `cli-`). Linux/macOS ứng dụng giao diện: chưa (mục 4).
- Nội dung đúng 2.7.1: `{"v":1,"product":"lotus-share","platform","arch","version","asset","size","sha256"}`; trường lạ ⇒ từ chối.
- `.sig` = JWS payload tách `<b64url(header)>..<b64url(chữ ký)>`, header `{"alg":"EdDSA","kid":"lotus-share-updater-2026"}`, chữ ký phủ
  `b64url(header) + "." + b64url(đúng các byte đã tải)` - cùng định dạng bản kê, kiểm bằng `verify_strict`, rồi mới phân tích JSON.
- URL dựng từ hằng số + `latest` đã kiểm cú pháp `^[0-9]{2}\.[0-9]{1,2}\.[0-9]{4}$` (chỉ chữ số ASCII; so phiên bản theo số từng phần, không so chuỗi):
  `https://github.com/tsumind-org/lotus-share/releases/download/v<V>/<tên>`. Không lấy URL từ dữ liệu tải về.
- Thứ tự kiểm, sai bước nào dừng + xoá tệp tạm: cỡ `.sig`/mô tả (≤ 1 KiB / 4 KiB) ⇒ chữ ký với khoá ghim ⇒ lược đồ ⇒ `product`/`platform`/
  `arch` khớp bản đang chạy ⇒ `version == latest` (2.2) VÀ `version` > bản đang chạy (`VERSIONING.md` mục 2) ⇒ `asset` đúng khuôn tên của cặp
  đó ⇒ tải (dừng ngay khi vượt `size`, ≤ 512 MiB) ⇒ `size` + SHA-256 trùng ⇒ (Android) chứng thư APK trùng vân tay ghim ⇒ giao trình cài.
- Khoá ghim rỗng ⇒ **fail closed**: chỉ hiện Tải thủ công, không bao giờ "tạm bỏ qua chữ ký".

### 2.4. Windows: Inno Setup theo người dùng (không chuyển Velopack)

- `PrivilegesRequired=lowest`, bỏ `PrivilegesRequiredOverridesAllowed`, `DefaultDirName={userpf}\TsuMIND\Lotus Share` (= `%LOCALAPPDATA%\Programs\...`),
  `UsePreviousAppDir=no`, lối tắt `{autoprograms}\TsuMIND\Lotus Share.lnk` + `{autoprograms}\TsuMIND\{cm:NetDoctorName}` (cổng
  `check-install-update.sh`, HD-0068), giữ `AppId` (winget đọc cùng khoá gỡ cài đặt HKCU).
- **Chuyển thư mục của bản theo người dùng cũ**: bộ cài cũ cho chọn "chỉ mình tôi" (`PrivilegesRequiredOverridesAllowed=dialog`) nên đã
  có bản ở `%LOCALAPPDATA%\Programs\Lotus Share`. Bộ cài mới KHÔNG chạy trình gỡ cũ (cài
  hỏng sau khi đã gỡ = máy không còn app; trình gỡ cùng `AppId` còn xoá khoá gỡ cài đặt + giá trị tự khởi động). Thay vào đó: `InitializeSetup`
  (trước mọi trang, kể cả trang gỡ bản theo máy) ghi nhớ `InstallLocation` cũ (HKCU `{AppId}_is1`) và giá trị `Run\lotus-share`; `ssPostInstall` (cài mới đã thành công) mới xoá thư mục
  cũ - CHỈ khi nó đúng hằng `{localappdata}\Programs\Lotus Share` - và đúng ba lối tắt cũ trỏ vào đó: `{userprograms}\Lotus Share.lnk`,
  `{userprograms}\Lotus Share - Sửa lỗi kết nối.lnk` (cả tên tiếng Anh `Lotus Share - Fix connection problems.lnk`), `{userdesktop}\Lotus
  Share.lnk` (có thì tạo lại trỏ tệp chạy mới). **Bước cuối cùng** của bộ cài (sau mọi việc gỡ, kể cả gỡ bản theo máy ở dòng HKLM dưới):
  ghi lại `Run\lotus-share` trỏ tệp chạy mới nếu trước đó có. Test nâng cấp có ca tự khởi động, ca lối tắt Desktop, ca có cả bản theo máy.
  Giữ Inno vì: bộ cài đã có ở mọi kênh (Release, winget đang duyệt), gỡ bản `tsudev-lotus` cũ, công cụ chẩn đoán mạng; Velopack thêm
  một định dạng gói + đổi thư mục chương trình lần nữa mà không thêm an toàn (mô tả gói ký vẫn bắt buộc). Lệch bảng 2.7 (Velopack,
  `winget upgrade`) khai ở `AGENTS.md` B.4; manifest winget chuyển `Scope: user` CÙNG bản phát hành đầu có Inno theo người dùng (manifest còn theo máy ⇒ winget có thể chạy bộ cài
  với quyền cao, `PrivilegesRequired=lowest` sẽ cài vào hồ sơ tài khoản quản trị).
- **Cập nhật ngầm**: app chạy bộ cài đã kiểm bằng `/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /CLOSEAPPLICATIONS /MOLAI=1` rồi thoát; mục
  `[Run]` có `Check` đọc `{param:MOLAI}` mở lại app sau khi cài. Inno cài nguyên tử theo tệp và có nhật ký gỡ, bản cũ hỏng khi cài dở thì
  vẫn có bộ cài trong `Cache\update` để Thử lại. Bộ cài chống hạ cấp lần hai: `DisplayVersion` (HKCU) so THEO SỐ từng phần LỚN HƠN
  phiên bản của mình ⇒ thoát (mã 1) khi chạy im lặng (cùng phiên bản = sửa cài đặt, vẫn cho; sửa 15/12/2026 từ "≥" khi làm modal).
- **Chống tráo tệp (TOCTOU)**: lõi Rust mở bộ cài đã tải chỉ cho chia sẻ ĐỌC (`share_mode` = `FILE_SHARE_READ`, cấm ghi/xoá/đổi tên), băm
  trên đúng handle đó, giữ handle tới khi tự `CreateProcess` bộ cài (`std::process::Command` trong lõi, không qua Dart).
- **Nhận biết kênh lúc chạy** (đường dẫn chuẩn hoá, so không phân biệt hoa/thường; KHÔNG so đường dẫn cứng cho Inno):
  | Dấu hiệu | Kênh | Cách cập nhật |
  | --- | --- | --- |
  | `InstallLocation` của khoá HKCU `{AppId}_is1` trùng thư mục tệp chạy (kể cả chỗ cũ `%LOCALAPPDATA%\Programs\Lotus Share`) | Inno theo người dùng (kể cả cài qua winget - winget chỉ chạy bộ cài này, đọc cùng khoá) | luồng 2.3 + chạy ngầm bộ cài (bộ cài tự chuyển sang chỗ `TsuMIND`) |
  | Nằm trong `\scoop\apps\lotus-share\` | Scoop | chạy ẩn `scoop update lotus-share` (không tự ghi đè tệp của Scoop), rồi mở lại |
  | Khoá HKLM `{AppId}_is1` trùng thư mục tệp chạy (bản theo máy) | Inno theo máy - chỉ có ở bản ≤ 26.11.1901 (không có mã CN2) hoặc người dùng tự cài theo máy | chỉ Tải thủ công. Luồng chuẩn (im lặng) không bao giờ chạm bản theo máy (2.7 `MUST NOT`). Bộ cài chạy CÓ giao diện thấy khoá HKLM ⇒ cảnh báo hai bản sẽ tranh cổng 53420 và đề nghị gỡ bản theo máy (một UAC, người dùng chọn, không bắt buộc) ở trang riêng TRƯỚC `ssInstall` - trình gỡ cùng `AppId` xoá `Run\lotus-share`, nên việc ghi lại `Run` luôn chạy sau |
  | Khác (bản `.zip` di động, bản tự dựng) | Không có trình cài | chỉ báo + Tải thủ công |
- **Tường lửa**: bộ cài theo người dùng không tạo được quy tắc tường lửa (cần quản trị). Lần đầu mở cổng 53420, Windows tự hỏi; quy tắc gắn
  đường dẫn tệp chạy - cập nhật cài đè cùng chỗ nên không hỏi lại. Công cụ "Sửa lỗi kết nối" vẫn tự xin quyền khi người dùng chạy.

### 2.5. Dữ liệu Windows về `%APPDATA%\TsuMIND\Lotus Share` (`INSTALL_LOCATIONS.md` mục 6)

Lần chạy đầu của bản mới: chưa có dấu `%APPDATA%\TsuMIND\Lotus Share\.da-chuyen` mà có `%APPDATA%\Lotus Share\settings.json` ⇒ chép mọi
tệp của thư mục cũ (tệp tạm + đổi tên nguyên tử), kiểm đủ (cỡ + băm từng tệp), ghi dấu `.da-chuyen` (nguồn, thời điểm); không xoá chỗ cũ
tới TM11 (`INSTALL_LOCATIONS.md` 6.1). Chép/kiểm lỗi ⇒ không ghi dấu, đọc tiếp chỗ cũ (không mất khoá TLS/thiết bị tin cậy), lần sau thử
lại. Test nâng cấp từ cài đặt thật của 26.11.1901 (6.3). Bộ đệm cập nhật:
`%LOCALAPPDATA%\TsuMIND\Lotus Share\Cache\update\`. Chế độ di động (`settings.json` cạnh `.exe`) giữ nguyên.

### 2.6. Android: `PackageInstaller` phiên cài đặt

Chọn APK theo `Build.SUPPORTED_ABIS[0]` (arm64-v8a ⇒ `arm64`, armeabi-v7a ⇒ `armv7`, x86_64 ⇒ `x64`). Sau luồng 2.3, lớp Kotlin kiểm
lần nữa bằng `PackageManager.getPackageArchiveInfo(..., GET_SIGNING_CERTIFICATES)`: `packageName` = của chính app, `versionCode` > bản
đang chạy, SHA-256 chứng thư ký trùng vân tay ghim của tên gói đó (tên đang phát hành: cùng giá trị `ANDROID_CERT_SHA256` của workflow - test chặn lệch); rồi mới ghi vào
phiên `PackageInstaller` (luồng ghi, không cần FileProvider), tính lại SHA-256 trên chính luồng ghi vào phiên - lệch băm đã kiểm ⇒
`abandon` (chống tráo tệp giữa lúc kiểm và lúc ghi) - rồi `commit`. Android bắt buộc một màn xác nhận của hệ điều hành (giới hạn
được phép). Cầu nối đổi `applicationId` nhận thêm một tên gói mới: mục 2.10. Bản Google Play (khi nộp, DP-0010) dùng In-App
Updates `IMMEDIATE`, bản dựng Play bỏ quyền `REQUEST_INSTALL_PACKAGES` và mã tự cài (chính sách Play cấm tự cập nhật ngoài Play).

Bổ sung (10-15/12/2026, rà #175): ~~kết quả phiên cài về qua receiver đòi quyền `protectionLevel="signature"` của chính app~~ - từ modal
(15/12/2026, HD-0214) kết quả về activity trung chuyển `UpdateStatusActivity` (`exported="false"`, PendingIntent đích danh): cài đè chính app thì
tiến trình cũ bị dừng, hệ điều hành mở activity này trong tiến trình bản MỚI ⇒ `Relaunch.kt` mở lại app đúng một lần (APP_INTEGRITY.md 2.7.2);
receiver động chết theo tiến trình cũ nên không làm được việc này. **Đo 15/12/2026 trên máy ảo Android 16 (targetSdk 37, app thử dùng
nguyên các tệp Kotlin này)**: (1) hệ điều hành gửi PendingIntent mà không cho mượn quyền mở màn hình, app nhắm 35+ mặc định cũng không ⇒
phải đặt `setPendingIntentCreatorBackgroundActivityStartMode(ALLOWED)` (API 34+) thì màn xác nhận mới hiện - thiếu là kẹt ở "Đang cài";
(2) sau khi cài đè, tiến trình mới không có cửa sổ nên `UpdateStatusActivity` bị chặn (`BAL_BLOCK`) - **Android 14+ KHÔNG tự mở lại được** (Android 14 đo 30/12/2026);
dự phòng: receiver `MY_PACKAGE_REPLACED` hiện thông báo "Đã cập nhật Lotus Share - chạm để mở lại" (cùng luật `Relaunch.shouldRelaunch`,
đã thấy hiện ở lần đo). Khi cài đè, Android huỷ mọi thông báo của gói, có lúc sau khi receiver đã hiện (Android 14: mất 3/12 lượt, 30/12/2026) ⇒
receiver kiểm lại sau 1,5, 3,5 và 6 giây, bị huỷ thì hiện lại (chủ động huỷ ngay sau khi hiện, máy ảo Android 14 và 16: bản sửa còn 48/48 lượt, 26.12.2701 còn 0/45,
run 52764423069; chưa bắt được lượt hệ điều hành huỷ thật để thử bản sửa). Người dùng tắt quyền thông báo (Android 13+) thì chỉ còn mở tay. Đây là giới hạn nền tảng (APP_INTEGRITY.md 2.7.2
cuối bảng); bảng 2.7.2 ghi "được mở activity trong tiến trình bản MỚI" là sai - phiếu gửi bộ quy ước. Chỉ mở màn xác nhận khi nó thuộc ứng dụng hệ thống, bỏ mọi cờ cấp quyền URI. `versionCode` mọi APK = build × 10
+ mã ABI (phổ thông = 0) cho cùng một thang; `releaseBuild` bỏ chữ số cuối trước khi so với `phien-ban.json` ⇒ **số build phát hành luôn đúng 8
chữ số** (`YYMMDDNN`), đổi khuôn này phải sửa `releaseBuild` cùng lúc.

### 2.7. Giao diện + CLI

- Modal (2.2/2.7): nút **Cập nhật ngay** chạy luồng ngay trong modal - tiến trình % + dung lượng, **Huỷ** (về modal, xoá tệp tạm), lỗi ⇒
  một câu + **Thử lại** + **Tải thủ công** (trang Release). Không mở trình duyệt ở luồng chuẩn. Khoá ghim rỗng/kênh không tự cài ⇒ chỉ
  **Tải thủ công**.
- Trước khi cài: đang gửi/nhận tệp ⇒ hỏi chờ xong (không cắt ngang việc dài); lưu trang đang mở để mở lại đúng chỗ.
- `lotus-share-cli update`: cùng luồng 2.3 cho tệp CLI; cài qua Scoop ⇒ in `scoop update lotus-share`; bản rời ⇒ tải vào tệp tạm cạnh
  tệp chạy, kiểm, đổi tên nguyên tử (Windows: đổi tên tệp đang chạy sang `<tệp>.lotus-share-ban-cu` rồi đặt tệp mới, băm lại, xoá bản cũ lần chạy sau;
  hậu tố riêng để không xoá nhầm `.old` người dùng tự đặt).

### 2.8. Mạng (E1/E2)

Chỉ thêm `github.com` (đường `releases/download`) và chuyển hướng `release-assets.githubusercontent.com` (E2) vào `network-egress.json`;
GET không kèm định danh/cookie, tôn trọng proxy hệ thống, thời hạn kết nối 10 giây.

### 2.9. Bản kê chung có chữ ký (25/12/2026, thay nguồn chuyển tiếp ở 2.2 cho ứng dụng)

Bản kê đã có mục `lotus-share` (kênh `github`, `scoop`), nên ứng dụng bỏ hẳn `phien-ban-v2.json`. Cơ chế: `docs/vi/CAP-NHAT-BAT-BUOC.md` mục 1. Các lựa chọn:

- **Kiểm ở lõi Rust** (`update/versions.rs`), dùng lại phép kiểm JWS của mô tả gói; hai bảng khoá tách nhau (`VERSIONS`, `UPDATER`). Dart chỉ giữ hộ
  cặp nội dung + chữ ký trong cài đặt, không có đường nào tự kết luận "có bản mới".
- **Bỏ mức tối thiểu đã lưu** (`toiThieu`): mọi bản mới đều khoá nên mức này chỉ còn nghĩa khi ngoại tuyến, và nó chưa ký. Đổi lại, máy ngoại tuyến quá
  7 ngày thì mở khoá, đúng APP_INTEGRITY 2.2 ("không biết có bản mới thì không khoá").
- **Không lùi về tệp chưa ký** khi không đọc được bản kê: lùi là cho kẻ chặn `tsumind.com` chọn nguồn yếu hơn.
- **CLI giữ `phien-ban-v2.json`**: CLI không có giao diện để khoá, chỉ nhắc khi có bản mới; `toiThieu` là mức chặn duy nhất của nó. Chuyển sau, cùng
  lúc quyết định CLI có khoá hay không. `update` của CLI vẫn chỉ cài gói có mô tả ký đúng.

### 2.10. Android: chuyển sang tên gói `com.tsumind.lotusshare` (26/12/2026, Phase TM7b)

Android coi tên gói khác là ứng dụng khác: không cài đè, không đọc được dữ liệu cũ. Làm hai bản phát hành.

- **Bản A (cầu nối, vẫn tên gói cũ)**: `UpdateInstaller.kt` nhận thêm đúng một tên gói ghim trong mã (`SUCCESSOR_PACKAGE`), ký bằng khoá riêng ghim kèm (ADR-0008), cùng luật
  `versionCode` và băm như gói thường. Tên gói đọc từ chính APK đã kiểm chữ ký, nên bỏ ý định thêm trường báo tên gói mới vào `phien-ban.json` (tệp chưa
  ký, ứng dụng không còn đọc từ mục 2.9).
- **Bản B (đổi `applicationId`)**: chỉ phát hành sau bản A. Bản không có mã cầu nối (26.12.2502 trở về trước) từ chối gói B ở phép kiểm lần hai và chỉ còn
  Tải thủ công; ghi chú phát hành và trang Tải về phải dặn xuất dữ liệu trước.
- **Trong modal**: tải xong mà gói mang tên mới thì dừng, nói rõ dữ liệu không tự sang, có nút Xuất dữ liệu; bấm Cài bản mới mới giao Android. Cài xong,
  ứng dụng cũ vẫn chạy và vẫn khoá: Mở bản mới, rồi Gỡ bản cũ (mở trang thông tin ứng dụng của Android, không xin thêm quyền). Lần mở sau thấy bản mới
  đã cài đúng chứng thư thì vào thẳng bước này.
- **Không chuyển thẳng dữ liệu giữa hai ứng dụng** (ContentProvider giữ bằng quyền `signature`): tiện hơn, nhưng mở một đường đọc khoá TLS và PIN của
  bản cũ chỉ để dùng một lần. Đổi lại, bản mới có danh tính mới, nên thiết bị khác đã lưu máy này phải thêm lại; modal nói rõ điều đó.
- **Bản B nhắc một lần** (`old_app_dialog.dart`): còn thấy gói cũ đúng chứng thư cũ thì hiện hộp thoại bỏ qua được, có Nhập dữ liệu (trang Sao lưu) và Gỡ
  bản cũ (trang thông tin ứng dụng của Android). Không hiện khi đang khoá hoặc đang truyền tệp; lần mở sau hiện lại nếu chưa từng nhắc.

## 3. Hệ quả

- **Cổng phát hành (`APP_INTEGRITY.md` 2.5 + 8.1)**: bản có CN2 KHÔNG được phát hành trước khi có cổng phiên bản mục 2 (đọc bản kê chung +
  modal khoá) và test "bản cũ thấy yêu cầu cập nhật" - SEC3/INT1 phải xong cùng đợt phát hành, không tách sau.
  24/12/2026: modal khoá XONG (có bản mới là khoá, bỏ Để sau, `locksApp`), nguồn vẫn là `phien-ban-v2.json` chưa ký; đọc bản kê chung có chữ
  ký và kiểm lại định kỳ (30 phút/6 giờ) CHƯA có.
  **Quyết định cho 26.12.2501 (24/12/2026)**: được hỏi "đồng ý phát hành bản kế tiếp trước, để đọc bản kê chung có chữ ký và kiểm lại định kỳ
  sang bản sau không", chủ dự án trả lời "Tôi ủy quyền cho phép bạn tự chọn các phương án/giải pháp chuyên nghiệp/hiện đại/tối ưu/hiệu quả và phù hợp
  nhất với dự án này"; agent chọn phát hành TRƯỚC, đọc bản kê chung có chữ ký + kiểm lại
  định kỳ làm ở bản kế. Lý do: bản này mang các bản vá bảo mật đã quá trần 24 giờ (có mục mức cao). Phần thiếu không mở đường cài gói giả: gói
  chỉ được cài khi mô tả gói ký hợp lệ (mục 2). Rủi ro còn lại: ai sửa được `phien-ban-v2.json` có thể khoá ứng dụng hoặc giấu bản mới; máy
  để ứng dụng chạy lâu không mở lại thì không thấy bản mới. Cập nhật một chạm lần đầu tới người dùng mà chưa thử nâng N-1 trên máy thật (chưa có
  bản N-1 nào mang mã này): nếu lỗi, bản kế vẫn khoá và người dùng phải bấm Tải thủ công. Thử N-1 trên Windows + Android thật TRƯỚC khi nâng
  `moiNhat` cho bản kế.
  (25/12/2026: đọc bản kê có chữ ký + kiểm lại định kỳ đã làm, mục 2.9, ra ở bản kế.)
  (25/12/2026: 26.12.2501 không Publish vì lỗi mở lại từ khay trên Windows; quyết định này áp cho 26.12.2502 thay thế.)

- Người dùng bản theo máy (≤ 26.11.1901) phải cài tay bản đầu tiên có CN2 một lần (bản cũ không có mã tự cài - `APP_INTEGRITY.md` 2.4);
  website + ghi chú phát hành nói rõ. Từ đó về sau một chạm.
- Lộ khoá updater = kẻ có khoá ký được gói giả cho mọi bản đã cài ⇒ khoá chỉ ở Environment `release`: chỉ thẻ `v*` (ruleset thẻ: chỉ quản
  trị tạo), người duyệt bắt buộc + `can_admins_bypass: false`. Nói thật: tài khoản người duyệt nằm trên máy agent và agent tự duyệt
  Environment theo ADR-0022/0024 bộ quy ước - rào chắn thật là ruleset thẻ + rà độc lập + CI xanh + job ký đối chiếu khoá công khai suy ra
  với khoá ghim trước khi ký. Xoay khoá = phát hành bản ghim hai khoá trước (như bản kê).
- Bản không có khoá ghim (dựng từ mã nguồn, khoá rỗng) không bao giờ tự cài.

## 4. Ngoài phạm vi CN2 (Phase sau)

- Linux (ngoại lệ ADR-0009 - Lotus Share làm Linux song song): AppImage tải + `rename` nguyên tử; APT/RPM in một lệnh. Thêm Phase riêng.
- Modal khoá theo bản kê toàn hệ (I2, mục 2.2) + huy hiệu 2.6: Phase SEC3/INT1. CN2 dùng chung nút Cập nhật ngay.

## 5. Kiểm thử (2.7, khai `silent_update: true` khi đủ)

Rust: (a) gói hợp lệ ⇒ trả tệp đã kiểm; (b) SHA-256 sai / cỡ sai / vượt cỡ ⇒ dừng, xoá tệp tạm; (c) chữ ký sai, `kid` lạ, `alg` khác, khoá
rỗng ⇒ dừng; (d) `version` ≤ bản đang chạy ⇒ dừng; (e) huỷ giữa chừng ⇒ không tệp tạm sót; (f) mô tả ký đúng nhưng `version` ≠ `latest`
⇒ dừng; thêm: `asset`/`platform`/`arch` lệch, trường lạ, `latest` sai cú pháp. Dart: modal (tiến trình, Huỷ, Thử lại, Tải thủ công),
nhận biết kênh Windows, chép dữ liệu lần chạy đầu. Kiểm tay 👤 Windows thật (không UAC, không cửa sổ cài) + Android thật mỗi bản lớn.

## 6. Khoá updater (👤 chủ dự án)

`scripts/tao-khoa-updater.sh` (chủ dự án chạy một lần trong terminal thật): tạo Environment `release` (chỉ thẻ `v*`, người duyệt bắt
buộc, `can_admins_bypass: false`), sinh Ed25519 trong bộ nhớ, khoá riêng vào secret `LOTUS_UPDATER_KEY` qua stdin (không ghi đĩa, không in), sao lưu tuỳ chọn `age -p`,
ghi khoá công khai `data/updater/jwks.json`. Agent ghim vào `packages/core/src/update/keys.rs` (test chặn lệch). Agent KHÔNG tự tạo/xoay khoá; cờ `--uy-quyen` (không sao lưu) chỉ
dùng khi chủ dự án ủy quyền rõ cho đúng khoá này trong phiên.
