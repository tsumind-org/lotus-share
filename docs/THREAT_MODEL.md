# THREAT_MODEL.md - Mô hình mối đe dọa Lotus Share (STRIDE)

> Tài liệu sống, theo `LANGUAGE_SELECTION.md` mục 5.2 quy tắc 5 và `SECURITY_BASELINE.md` mục 4.5. Cập nhật **trước** khi viết mã
> tính năng chạm mạng, dữ liệu hay quyền (vd. QR kết nối `lotus://connect`, ADR-0002). Cơ chế chi tiết + lịch sử thay đổi bảo mật:
> [`docs/vi/KIEN-TRUC-BAO-MAT.md`](vi/KIEN-TRUC-BAO-MAT.md) (không chép lại ở đây). Đặc tả giao thức: [`GIAO-THUC-LOTUS-V2.md`](GIAO-THUC-LOTUS-V2.md).
>
> Bản đầu: 08/12/2026 (Phase NN1b). Xem lại: mỗi lần đổi giao thức, thêm đường mạng, hoặc chậm nhất 31/03/2027.

## 1. Hệ thống và ranh giới tin cậy

```text
 [Máy A: app Flutter + lõi Rust]  <-- UDP multicast 224.0.0.168 / ff12::1075:5ea0 :53420 (khám phá) -->  [Máy B]
              |                   <-- HTTPS mTLS :53420  /api/lotus/v2/*  (đăng ký, phiên, tải tệp)   -->
              |                                                                       ^ RB2: mạng LAN không tin cậy
              | RB3: HTTPS tới tsumind.com (E1 - bản kê phiên bản có chữ ký Ed25519, chỉ đọc)
              v
 [Cloudflare Worker lotus-share: website tĩnh]    RB4: chuỗi cung ứng (GitHub Actions, crates.io, pub.dev, npm)
 RB1: hệ điều hành + thư mục người dùng (tệp nhận được ghi vào đây)
```

| Ranh giới | Bên trong (tin) | Bên ngoài (không tin) |
| --- | --- | --- |
| RB1 | Tiến trình app, cài đặt (khóa TLS riêng), thư mục lưu đã chọn | Tên tệp/đường dẫn do máy gửi khai, nội dung tệp |
| RB2 | Thiết bị yêu thích đã so vân tay | Mọi máy khác trong LAN/Wi-Fi (kể cả Wi-Fi công cộng) |
| RB3 | Bản kê phiên bản đã kiểm chữ ký bằng khoá ghim (CLI: `phien-ban-v2.json` qua HTTPS) | Mạng trung gian, DNS, máy chủ tệp tĩnh |
| RB4 | Commit trên `main` đã qua CI + ruleset | Gói phụ thuộc mới, action bên thứ ba, PR từ tài khoản ngoài |

Kẻ tấn công giả định: máy trong cùng LAN (nghe lén, giả gói multicast, dò cổng, đoán PIN, gửi dữ liệu dị dạng); kẻ chặn đường
mạng tới website; kẻ đầu độc phụ thuộc. Ngoài phạm vi: máy đã bị chiếm quyền, người dùng tự chấp nhận tệp từ máy lạ.

## 2. STRIDE theo thành phần

Ký hiệu: S giả mạo, T sửa đổi, R chối bỏ, I lộ thông tin, D từ chối dịch vụ, E leo quyền. "Còn lại" = rủi ro dư, ghi việc ở mục 4.

### 2.1. Khám phá thiết bị (UDP multicast, `packages/core/src/multicast/`, `discovery/`)

| | Mối đe dọa | Biện pháp | Còn lại |
| --- | --- | --- | --- |
| S | Máy lạ phát gói khai tên/vân tay của thiết bị yêu thích | Gói multicast chỉ để HIỆN thiết bị; mọi kết nối sau đó ghim vân tay trong bắt tay TLS (client) + mTLS (server) - vân tay giả không qua được TLS | Danh sách thiết bị có thể hiện mục giả trùng tên (người dùng thấy, không tự gửi) |
| T | Sửa gói trên đường | Gói không mang dữ liệu tin cậy; cổng/giao thức đọc lại qua HTTPS đã ghim | - |
| I | Lộ tên thiết bị, kiểu máy, cổng trong LAN | Chấp nhận (D1); người dùng đổi tên thiết bị được; tắt "nhận" khi không dùng | Lộ sự hiện diện trong LAN |
| D | Lũ gói multicast/JSON lớn | Giới hạn kích thước gói UDP; bỏ gói hỏng không panic | Chưa fuzz bộ phân tích gói ⇒ mục 4 |

### 2.2. API HTTPS `/api/lotus/v2/` (`packages/core/src/http/`)

| | Mối đe dọa | Biện pháp | Còn lại |
| --- | --- | --- | --- |
| S | Giả máy gửi/nhận | Chứng thư TLS tự sinh, danh tính = SHA-256 DER; client ghim vân tay trong bắt tay, server bắt mTLS và bỏ gói đăng ký vân tay lệch chứng thư | Lần gặp đầu tin theo kiểu TOFU (so vân tay bằng mắt khi thêm yêu thích) |
| T | Sửa dữ liệu trên đường | TLS 1.2/1.3 (rustls + aws-lc-rs, ưu tiên trao đổi khoá hậu lượng tử `X25519MLKEM768` - ADR-0005); tùy chọn checksum tệp nhận | Chế độ HTTP (người dùng tự tắt mã hóa) không có toàn vẹn - cảnh báo trong Cài đặt |
| R | Máy gửi chối đã gửi | Lịch sử nhận lưu cục bộ kèm vân tay | Không có bằng chứng mật mã gửi bên thứ ba (chủ ý: không máy chủ) |
| I | Nghe lén nội dung | TLS; không proxy hệ thống, không theo chuyển hướng | HTTP khi người dùng tắt mã hóa |
| D | Lũ kết nối, phiên treo, tệp khổng lồ | 64 kết nối đồng thời, 8 mỗi IP, một phiên tải lên; PIN sai 3 lần ⇒ 429 (theo khối /64 IPv6) | Chưa fuzz DTO JSON ⇒ mục 4 |
| E | Bỏ qua bước Chấp nhận | Mọi phiên cần bấm Chấp nhận; Lưu nhanh chỉ cho yêu thích nhận diện bằng vân tay mTLS (không tin vân tay tự khai ở HTTP) | - |

### 2.3. Nhận tệp (lõi `http/server/v2.rs`, `util/filename.rs`; app `receive_controller.dart`)

| | Mối đe dọa | Biện pháp | Còn lại |
| --- | --- | --- | --- |
| T/E | Tên tệp `../../.bashrc`, đường dẫn tuyệt đối, tên thiết bị Windows (`CON`), ký tự cấm | `filename::normalize` làm sạch tên do máy gửi khai theo luật hệ tệp đích (Windows/FAT, HFS/APFS, POSIX), cắt 255 byte; ghi trong thư mục người dùng chọn | Chưa fuzz `normalize` ⇒ mục 4 |
| T | Ghi đè tệp sẵn có | Đổi tên khi trùng | - |
| D | Đầy đĩa | Người dùng thấy kích thước trước khi Chấp nhận | Không có hạn mức đĩa tự động |
| E | Tệp thực thi được mở tự động | App không tự mở/chạy tệp nhận; Android SAF ghi qua mô tả tệp (khối `unsafe` `from_raw_fd` có `// SAFETY:`) | Gom `unsafe` về một mô-đun FFI ⇒ mục 4 |

### 2.4. Văn bản và bộ nhớ tạm

| | Mối đe dọa | Biện pháp | Còn lại |
| --- | --- | --- | --- |
| I | App đọc lén bộ nhớ tạm | Nút Dán chỉ đọc khi người dùng bấm (Phase LS1-A); không tự đọc nền | - |
| T | Văn bản nhận chứa liên kết độc | Hiển thị dạng văn bản thuần; nút Mở chỉ cho `https` qua kiểm cú pháp (`link_policy.dart`) và luôn hỏi lại kèm địa chỉ đầy đủ (ADR-0006) | Người dùng có thể đồng ý mở liên kết lừa đảo `https` |
| S/T | App bị lợi dụng mở URL ngoài danh sách trắng (scheme lạ, tên miền đồng hình, chuyển hướng) | Mọi lối ra của app qua `allowedAppLink`: chỉ `https` tới `tsumind.com`/`*.tsumind.com`, modal xác nhận, mở chuỗi tuần tự hoá lại (ADR-0006, PRODUCT_POLICY 3.9) | Chuyển hướng mở trên host `*.tsumind.com` (trách nhiệm repo website) |

### 2.5. Bắt buộc cập nhật + cập nhật một chạm (`packages/core/src/update/`, `app/lib/util/update_gate.dart`, ADR-0004)

| | Mối đe dọa | Biện pháp | Còn lại |
| --- | --- | --- | --- |
| S/T | Giả hoặc phát lại bản kê phiên bản để khoá app, giấu bản mới, dẫn sang trang độc | Chữ ký Ed25519 kiểm bằng khoá ghim TRƯỚC khi đọc JSON; hạn ≤ 7 ngày; từ chối bản ký trước bản đã lưu; không theo chuyển hướng; URL tải dựng từ hằng số | Chặn mạng thì giấu được bản mới (như mất mạng). Khoá bản kê lộ ⇒ khoá được app nhưng không cài được gói giả. CLI và app 26.12.2502 còn đọc tệp chưa ký |
| S/T | Gói cập nhật giả (chiếm GitHub Release, website, DNS, mạng giữa) | Mô tả gói `_update-<nền tảng>-<kiến trúc>.json` ký Ed25519 bằng khoá updater riêng sản phẩm (Environment `release`: chỉ thẻ `v*` do quản trị tạo, người duyệt + `can_admins_bypass: false`), khoá công khai ghim trong lõi Rust; kiểm chữ ký TRƯỚC khi đọc JSON, rồi `product`/`platform`/`arch`, `asset` đúng khuôn, `size` + SHA-256 tệp tải; Android kiểm thêm chứng thư APK trùng vân tay ghim + `packageName` là của chính app hoặc đúng một tên gói mới ghim trong mã (ADR-0004 mục 2.10); khoá ghim rỗng ⇒ fail closed (chỉ Tải thủ công) | Lộ khoá updater ⇒ ký được gói giả. Người duyệt Environment là tài khoản trên máy agent (ADR-0022/0024) - rào chắn thật: ruleset thẻ, rà độc lập, job ký đối chiếu khoá ghim; xoay = phát hành bản ghim hai khoá trước |
| T | Hạ cấp (phát lại mô tả gói cũ ký thật, hoặc mô tả cũ đặt dưới thẻ mới) | `version == latest` VÀ `version` > bản đang chạy; bộ cài Inno chạy im lặng thoát mã 1 khi `DisplayVersion` (HKCU) đã MỚI HƠN mình (so theo số, CI `inno` ca 7); Android `versionCode` > bản đang chạy | `latest` từ tệp chưa ký (chuyển tiếp) chỉ chọn được bản chính thức mới hơn, không hạ được |
| S/E | App khác trên máy giả kết quả cài để Lotus Share mở intent tuỳ ý (trao quyền đọc dữ liệu app) hoặc tự bật app | Kết quả phiên cài về `UpdateStatusActivity` `exported="false"` qua PendingIntent đích danh do chính app tạo (app khác không mở được); chỉ xử lý đúng `sessionId` đang chờ; chỉ mở màn xác nhận của ứng dụng hệ thống, bỏ mọi cờ cấp quyền URI. Tự mở lại (`Relaunch.kt`) chỉ khi bên cài là chính app + `versionCode` trùng dấu ghi trước `commit` + vừa cập nhật ≤ 5 phút + chưa mở cho lần này | - |
| T/E | Tráo tệp đã kiểm trước khi cài (TOCTOU), tệp tạm sót | Tệp tạm trong thư mục riêng của người dùng (`%LOCALAPPDATA%\TsuMIND\Lotus Share\Cache\update`, Android `cacheDir`), Windows giữ handle chỉ chia sẻ ĐỌC từ lúc băm tới khi lõi tự chạy bộ cài; Android băm lại trên luồng ghi vào phiên `PackageInstaller`, lệch ⇒ `abandon`; xoá khi lỗi/huỷ và dọn lúc khởi động. CLI `update`: thư mục tạm riêng (0700, tên ngẫu nhiên) cạnh tệp chạy; Linux đổi tên đè nguyên tử, Windows phải đóng handle để đổi tên nên băm lại sau khi đặt, lệch ⇒ trả bản cũ; tiến trình bị giết giữa lúc tải có thể để sót thư mục tạm (chấp nhận) | Tiến trình cùng người dùng đã chạy mã tuỳ ý thì sửa được chính app - ngoài phạm vi |
| T/E | Chèn lệnh vào tiến trình cập nhật (Scoop, bộ cài) | Lõi Rust tự tạo tiến trình: đường dẫn bộ cài lấy từ gói đã kiểm, tham số cố định; lệnh PowerShell cho Scoop là hằng, PID qua biến môi trường - Dart không đưa chuỗi nào vào lệnh | - |
| T | Một job dựng bị chiếm thay gói của nền tảng khác trước khi băm và phát hành | `tools/gop_goi.py`: mỗi artifact chỉ được mang đúng tên tệp của nó, gói phải trùng cỡ và SHA-256 trong mô tả đã ký; APK kiểm lại chứng thư ở `publish` | Job bị chiếm vẫn sửa được gói của chính nó. Tên artifact chưa gắn với job tạo ra nó: job bị chiếm có thể tải lên artifact mang tên một ô ARM tuỳ chọn (`continue-on-error`) trước job thật, rồi `ky-goi` ký mô tả cho gói đó. Rà opus 31/12/2026, việc tương lai: chỉ nhận ô ARM khi `needs.<job>.result == success`, tách CLI ARM thành job riêng |
| E | Cập nhật gây UAC/chạy với quyền cao | Cài theo người dùng (`PrivilegesRequired=lowest`), không UAC ở luồng chuẩn; gỡ bản theo máy cũ chỉ khi người dùng chạy bộ cài có giao diện | Quy tắc tường lửa do Windows hỏi lần đầu (không tạo được khi không có quyền quản trị) |
| D | Khoá app khi không có bản để cập nhật, hoặc bản kê khổng lồ làm treo | Mọi lỗi đọc bản kê ⇒ không khoá; `latest` theo kênh + nền tảng chỉ nâng khi đã tải được; mỗi lượt ≤ 5 giây, ≤ 128 KB; tải gói dừng khi vượt `size`, ≤ 512 MiB | Khoá ký bản kê ở máy chủ tsumind.com (ngoài repo này) |
| I | Lộ thông tin máy khi kiểm/tải | GET không kèm định danh, cookie, telemetry (ADR-0008, E1/E2); khai `network-egress.json` | - |

### 2.6. Website `lotus.tsumind.com` (Cloudflare Worker, `website/`)

| | Mối đe dọa | Biện pháp | Còn lại |
| --- | --- | --- | --- |
| S/T | Sửa trang Tải về trỏ tệp độc | Deploy chỉ từ CI tầng 0 (environment `production`, chỉ `main`, kiểm SHA đã qua CI); tệp tải về ở GitHub Release kèm SHA256SUMS ký Sigstore + chứng thực SLSA | Token Cloudflare lộ ⇒ xoay theo `SECURITY_BASELINE` 12.3 |
| I/E | XSS, nhúng khung | Trang tĩnh, không biểu mẫu, không script bên thứ ba; header CSP, HSTS, `X-Frame-Options`, `nosniff` (kiểm bằng `check-hosts.sh`) | - |

### 2.7. Chuỗi cung ứng và phát hành (RB4)

| | Mối đe dọa | Biện pháp | Còn lại |
| --- | --- | --- | --- |
| T | Gói phụ thuộc độc/có lỗ hổng | `Cargo.lock` `--locked`, `pubspec.lock`, `npm ci --ignore-scripts`; `tools/osv_scan.py` chặn CI; Dependabot; CodeQL; gitleaks | Chưa `cargo deny` ⇒ mục 4 |
| T | Action bên thứ ba bị chiếm | Mọi action ghim SHA; `permissions` tối thiểu; không checkout mã chưa tin trong job có bí mật | - |
| S | Giả bộ cài | APK ký khóa riêng (vân tay ghim trong workflow); SHA256SUMS ký Sigstore keyless; SBOM SPDX | Windows chưa có Authenticode (SignPath đang chờ) |

**Chuyển chỗ cài đặt Windows** (10/12/2026, `INSTALL_LOCATIONS.md` mục 6): khoá TLS riêng nằm trong `settings.json` được chép sang
`%APPDATA%\TsuMIND\Lotus Share` và còn một bản ở `%APPDATA%\Lotus Share` tới TM11. Cả hai cùng thư mục người dùng, cùng quyền (RB1)
nên không thêm đối tượng đọc được; đặt lại cài đặt ở bản này không xoá bản cũ - TM11 phải xoá.

## 3. Cảnh báo code scanning được chấp nhận (dismiss có lý do)

Theo `SECURITY_BASELINE.md` mục 4.5: chỉ dismiss khi có lý do ở đây; **Code-Review** và **Branch-Protection** KHÔNG dismiss (ADR-0011).

| Cảnh báo | Lý do | Xem lại |
| --- | --- | --- |
| Scorecard `Maintained` | Repo tạo dưới 90 ngày (đổi tên/chuyển org 11/2026); tự hết khi đủ tuổi - không sửa được ở mức mã | 31/03/2027 |
| Scorecard `Fuzzing` | Chưa có fuzz; đang làm (mục 4, Phase NN1b) - để MỞ tới khi có `cargo-fuzz` + workflow lịch | khi có fuzz |
| Scorecard `Vulnerabilities` | Chỉ còn các mã đã chấp nhận có hạn trong `tools/osv_scan.py` (`ACCEPTED`, xem `vi/KIEN-TRUC-BAO-MAT.md` mục 5): WebRTC đang tắt, `rsa` 0.9 chỉ sinh khóa/xác minh, cảnh báo "ngừng bảo trì". Scorecard không đọc danh sách chấp nhận | 31/03/2027 |
| Scorecard `Code-Review`, `Branch-Protection` | KHÔNG dismiss - phiên điều phối áp ruleset 1 người duyệt (ADR-0011) | - |

**Cảnh báo Dependabot để mở có lý do** (rà sâu 24/12/2026): GHSA-rr9w-vmjp-9cg9 (`pillow` <= 13.0.0, mức trung bình, chưa có bản vá) -
`ImageMath` chia/lấy dư số nguyên làm sập tiến trình. Pillow chỉ có ở `tools/requirements-kiem-kieu.txt` (job kiểm kiểu của CI) và công cụ
logo chạy tay trên ảnh của chính repo; không mã nào gọi `ImageMath`, không đi vào sản phẩm. KHÔNG dismiss: tự đóng khi nâng bản vá.
Xem lại 31/03/2027.

**Workflow đỏ chấp nhận tạm** (rà sâu 10/12/2026): lượt `Dependabot Updates` 48475129598 (`css-what`, 10/12 11:51) đỏ vì Dependabot
không tự nâng được phụ thuộc bắc cầu (`security_update_not_possible`); lỗ hổng đã vá bằng `overrides` ở `website/package.json`
(#170), Dependabot alerts mở = 0, `npm audit` = 0. Lượt cũ không chạy lại được; tự hết khi có lượt Dependabot kế (lịch hằng tháng).

## 4. Việc còn lại (theo dõi ở `docs/PLAN.md` Phase NN1b, SEC3)

1. Fuzz: DTO `/api/lotus/v2/`, gói multicast, `filename::normalize` (`cargo-fuzz`, workflow lịch).
2. `#![forbid(unsafe_code)]` cho lõi + CLI; gom 3 khối `from_raw_fd` vào mô-đun `android_fd`.
3. `cargo deny` (giấy phép, nguồn, lỗ hổng) trong CI.
4. Ký tệp phiên bản (`app-integrity.json`, APP_INTEGRITY) để kẻ chiếm website không khoá/đổi hướng được app.
5. Giao thức/định dạng mới mang `v=` + tên thuật toán (QR `lotus://connect`, ADR-0002); cập nhật mục 2 trước khi viết mã.
