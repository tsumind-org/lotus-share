# STATE.md - Trạng thái project Lotus Share (repo tsudev-org/lotus-share, trước đây tsudev-lotus)

> **Phiên kế tiếp (phiếu toàn hệ 20261117-P2):** đọc `~/projects/logs/handover/20261117-P2_ke-hoach-phan-phoi-tin-cay-da-nen-tang.md` hàng 3 (`lotus-share`) ở mục 3
> và `.standards/docs/DISTRIBUTION_TRUST.md` (chuẩn v3.7.0) + `.standards/docs/VERSIONING.md` mục 2. Khuôn thẻ/tên tệp mới chỉ áp
> cho bản phát hành KẾ TIẾP, đọc mục 2.4 (updater đã cài) trước khi đổi.

> **Phiên kế tiếp (từ 20/11/2026): đọc TRƯỚC phiếu `logs/handover/20261119-03_ban-giao-phien-sau-uy-quyen-moi.md`** - ủy
> quyền mới của chủ dự án 19/11 (tự duyệt/gộp PR + xử lý GitGuardian; tự mở trình duyệt nộp báo nhầm antivirus và lập
> phiếu cho mọi repo cần nộp; tự làm việc phía agent của `docs/vi/APPLE-IOS-MACOS.md`) kèm giới hạn, và thứ tự việc.

> Agent đọc file này ở đầu mỗi phiên và cập nhật ở cuối mỗi phiên.
> Quy trình: `.standards/docs/AGENT_PROTOCOL.md`.

## Hàng đợi task (làm từ trên xuống)

- [ ] **Phiên kế tiếp đọc `logs/handover/20261227_BG-0044_phat-hanh-2701-va-app-iphone.md` mục 6 trước**: 26.12.2701 đã phát hành 30/12; Phase IOS1 còn chờ 👤 thử iPhone thật.
- [x] **#258 đã gộp 27/12** (`895f61ee`): app iPhone gửi/nhận hai chiều đạt trên iPhone 8 (iOS 16) và iPhone mới nhất giả lập, phần Chia sẻ viết lại, xin chạy
      nền khi đang truyền. Hai phần sau CHƯA thử trên máy thật. Kèm hai lỗi của mọi nền tảng, vào BẢN KẾ sau 26.12.2701: hộp "Mở tệp tin" hết giờ đóng nhầm màn vừa mở
      (có thể huỷ lượt gửi, có từ các bản trước), cỡ chữ lớn đẩy nút khỏi màn Nhận.
- [x] **Phiên 29/12: HD-0245 + token qua kho**: website đổi sang đường dẫn tiếng Anh, đường cũ 301 (`website/scripts/duong-cu.mjs`, `/ung-ho` về trang chủ theo ADR-0047);
      `scripts/deploy-website.sh` lấy token qua `tsu-kv`, chạy đúng khi có `CDPATH`/symlink; bỏ `nhap-token-cloudflare.sh`; `server/Dockerfile` dựng trên bookworm (CHƯA dựng thử,
      máy không có docker). Chụp lại `ban-quyen.json` (issue #263). Còn: `tools/day-khoa-ky-android.sh` vẫn đọc thẳng tệp khoá ký (do chủ dự án chạy, xét ngoại lệ ADR-0058 mục 3 trước 01/03/2027).
- [ ] HD-0248: đã chuyển lệnh kiểm chứng khỏi trang tải sang README (30/12). Production ĐẠT 30/12 (13 trang, 0 vi phạm). Chỉ còn lệnh `scoop bucket add`, chờ phiên `tsumind` thử xong bằng Scoop thật.
- [x] 30/12: #266 lên production, 16 đường cũ 301 đúng, phiếu HD-0245 và HD-0101 đóng, issue #263 đóng. Gửi HD-0318 (báo nhầm antivirus toàn hệ) cho phiên điều phối.
- [x] 30/12: bộ quy ước v13.181.0 (#268): ADR-0064, mục 4.1 chọn mô hình hai chiều (HD-0314). Không đổi cổng nào của repo.
- [ ] Đo lại VirusTotal 30/12: 26.12.2502 còn 2/74 (Cylance, DeepInstinct; APEX đã gỡ), 26.12.2701 còn 1/74 (APEX, mới nộp). Từ 02/01/2027 chạy lại workflow **Đo lại VirusTotal**,
      ghi ngày gỡ vào `docs/store/antivirus.md`, hãng chưa gỡ thì nộp lại.
- [ ] Token CI `lotus-share-ci-20261225` (hạn 23/01/2027) rộng hơn cần (có DNS Write): xoay sang token hẹp trước hạn.
- [ ] **HD-0294 (28/12, #261 đã gộp, `logs/handover/20261228_HD-0294_ten-environment-va-tach-buoc-ky.md`)**: đã nâng bộ quy ước v13.178.0, sửa `scripts/deploy-website.sh` (KN-0090), ghi luật cập nhật
      iOS vào Phase IOS1. Còn: đổi `ky-android` sang `release` theo ADR-0063 mục 2.3, mã đã gộp ở #254 (31/12), áp dụng lần đầu ở 26.12.3102; đóng khi bản đó công bố.
- [ ] **Phase IOS1, đợt 29/12 (#264 đã gộp)**: app iPhone đọc kênh `appstore`, chỉ nhắc cập nhật, dưới `min` mới khoá (trước đó đọc kênh `github` nên bị khoá theo bản Windows/Android);
      dò quyền Mạng cục bộ bị từ chối; sửa tràn giao diện ở cỡ chữ lớn; hồ sơ App Store rà lại. Kèm lỗi của MỌI nền tảng, vào BẢN KẾ sau 26.12.2701: màn gửi đã xong còn mở mà
      máy khác gửi tới thì màn đó hiện sai và nút Hoàn thành đóng nhầm phiên nhận (`progress_page.dart`, test `transfer_pages_large_text_test.dart`).
      Màn truyền cũ đóng cũng không còn tắt giữ sáng của màn mới (`keep_awake.dart`). Còn 👤 thử máy thật (`docs/PLAN.md` IOS1). Cầu nối Rust-Dart: sinh bằng `~/.cache/frb212/bin` (2.12.0), bản 2.13.0 ở `~/.cargo/bin` tự nâng phụ thuộc và xoá `*.mapper.dart`.
- [ ] Dependabot #62 (Pillow, GHSA-rr9w-vmjp-9cg9, mức trung bình): chỉ dùng ở `tools/`, không gọi `ImageMath`. 27/12 chưa có bản vá (mới nhất 13.0.0); có thì nâng ghim.
- [x] **Phase WEB1 (27/12)**: trang Tải về hiện một nút đúng thiết bị, xem `docs/PLAN.md`. Bản phát hành không có gói Windows ARM nên máy đó nhận bộ cài x64.
- [x] **ƯU TIÊN 1 - PHÁT HÀNH 26.12.2502 XONG 25/12/2026** (rà sâu 24/12: bản vá bảo mật chờ quá trần 24 giờ; gồm GHSA-hxmj mức cao ở #201). Đã gộp 24/12: #216
      Flutter 3.50.3 (Windows x64/ARM64, Linux x64/ARM64, CLI dựng được ở run 51564575498; job Android đỏ vì `ky-android` không nhận nhánh), #217.
      #225 sửa `versionCode` APK tách ABI sai do Flutter 3.50 + cổng `aapt2`. #232 (rà opus 2 lượt, lượt 2 ĐẠT): có bản mới là KHOÁ
      ngay, bỏ Để sau, modal bị điều hướng đóng thì hiện lại; `phien-ban.json` chỉ cho bản 26.11.1901 trở về trước (số nhân 10), bản mới đọc
      `phien-ban-v2.json` (`docs/vi/CAP-NHAT-BAT-BUOC.md` mục 1.1). Đã xong: build thử run 51606364260 xanh mọi đích, 4 APK ký
      đúng `versionCode`; thử Linux thật trong mạng cách ly 24/12 (tar.gz + AppImage mở trên cài đặt của 26.11.1901, giữ khoá TLS + tên máy, nhận tệp
      từ CLI mới và CLI 26.11.1901 đúng SHA-256, khoá khi dưới mức tối thiểu; CLI gửi/nhận hai chiều không Internet); hoãn SEC3/INT1 sang bản
      kế (ADR-0004 mục 3). Các bước: (1) gộp PR nâng phiên bản rồi gắn thẻ (26.12.2501 đã thay, xem dưới); (2) 👤 duyệt HAI lần ở run của thẻ: `ky-android` ngay đầu, `release` khi
      dựng xong; VirusTotal có thể đỏ vì báo nhầm (26.11.1901 đã gặp) ⇒ nộp báo nhầm, chủ dự án quyết Publish; (3) 👤
      thử tệp trong Release NHÁP trên Windows + Android thật (cài đè, gửi/nhận, khay) rồi bấm Publish; (4) khi Scoop + pkg.tsumind.com đã có bản mới: sửa CẢ
      HAI tệp phiên bản, chụp lại `ban-quyen.json`, điền `relaunch.device_check` ở lần cập nhật N-1 đầu tiên (từ bản sau).
      **25/12: `v26.12.2501` ký xong nhưng KHÔNG Publish, thay bằng 26.12.2502.** Thử Windows thật bằng tệp trong nháp thấy lỗi: thu về khay rồi mở lại
      thì ra cửa sổ thứ hai không nhận được tệp (`notifyRunningInstance` hạn 100 ms, ngắn hơn lần bắt tay TLS đầu trên Windows). Phần còn
      lại đạt: Windows giữ danh tính, gửi/nhận hai chiều với 26.11.1901, khoá cập nhật, thu về khay; Android 14 máy ảo cài đè 26.11.1901, giữ danh
      tính, nhận tệp. Nháp 26.12.2501 giữ nguyên để đối chiếu, KHÔNG Publish. Nháp `v26.12.2502` (run
      51728709645) đã ký và kiểm: 32/32 mã băm + chứng thực nguồn gốc, 7/7 mô tả gói, `versionCode` 261225020-023, đúng chứng thư APK. Windows thật (thư mục riêng)
      và Android 14 máy ảo ĐẠT, gồm gửi từ Android qua chia sẻ `content://` và bộ chọn tệp. VirusTotal: chỉ bộ cài Windows x64 bị gắn cờ 3/74
      (`docs/store/antivirus.md`). Chủ dự án thử bộ cài đè ổn và Publish 21:03 25/12. Scoop đã có
      bản mới, mã băm khớp. `pkg.tsumind.com` có bản mới (run 51784583906, cài thử 8/8 hệ). #245 nâng hai bản kê, đã kiểm trên
      `lotus.tsumind.com` và `lotus.tsudev.com`; bản kê chung đã nâng github + scoop. Phiếu WEB-0053 gửi website chính.
- [ ] Báo nhầm antivirus 26.12.2502: ĐÃ NỘP cả ba hãng 25/12 (`docs/store/antivirus.md`). Còn: quét lại VirusTotal từ 28/12, ghi ngày gỡ; hãng nào chưa gỡ thì nộp lại.
- [x] **ĐÃ PHÁT HÀNH 26.12.2701 (bản cầu nối Android) 30/12/2026 16:57**. Chủ dự án chấp nhận đích danh cờ APEX 1/74. Website, Scoop, `pkg.tsumind.com` và bản kê
      (#277) đều đã lên 2701; phiếu WEB-0058 đã gửi website chính.
      Cập nhật một chạm thật từ 26.12.2502: Windows ĐẠT (run 52741498512, tự mở lại sau 4 giây, giữ danh tính); Android 16 ĐẠT (run 52742404530); Android 14 cập nhật
      được cả 12 lượt nhưng 3 lượt mất thông báo "chạm để mở" (run 52742404530, 52743535231, 52758392683), sửa ở nhánh `fix/android-thong-bao-sau-cap-nhat` (#278), vào bản kế; đo trên
      máy ảo Android 14 và 16 bằng `tools/do_thong_bao_cap_nhat.py`. MÔ PHỎNG, kịch bản chủ động huỷ ngay sau khi hiện (run 52764423069): bản sửa còn 48/48, 2701 còn 0/45 (loại 3
      lượt lệnh huỷ không kịp chạy). Đo tự nhiên (run 52763015446): 72/72 so với 69/72, 3 lượt thiếu là chưa gửi, không phải bị huỷ ⇒ CHƯA quan sát được bản sửa cứu một lượt bị hệ điều hành huỷ thật.
      Hai lỗi đã biết trong 2701, sửa ở #272 cho bản kế: Dừng → đổi tên/cổng → Bắt đầu vẫn quảng bá tên và cổng cũ; mạng Wi-Fi đã chặn vẫn bị quét.
- [ ] **PHÁT HÀNH 26.12.3102 (Android tên gói mới `com.tsumind.lotusshare`, khoá ký mới)**. #254 đã gộp 31/12/2026 (`1e509146`), `main` xanh cả năm workflow; bản dựng thử toàn tuyến
      xanh (run 52788261808). Máy ảo Android 14 + 16, khoá tạm, 2701 → mã mới: mọi ca của ứng dụng ĐẠT, gồm xuất dữ liệu, cài cạnh nhau, nhập, gỡ bản cũ từ hai phía, gói ký khoá lạ bị từ
      chối, cập nhật kế trên tên mới (run 52799390358, 52804246049, 52805680849; kịch bản ở commit `bb171ddb`). Các nhóm báo đỏ trong ba lượt đó là lỗi kịch bản: chạm nhầm nút xem
      trước, giải mã logcat, chờ thông báo quá ngắn (Android báo cập nhật xong muộn 15 giây), `uiautomator` tự sập. Không lượt nào xanh trọn 8/8 nhóm.
      Thẻ `v26.12.3101` đã đẩy 31/12 nhưng KHÔNG có Release (run 52825160160): ký APK bằng khoá thật ĐẠT, bước gom gói dừng vì `download-artifact` với mẫu `windows*` khớp đúng
      một artifact thì không tạo thư mục mang tên nó. Thẻ không dời, không xoá được nên đi số 26.12.3102; quy trình sửa thành một bước tải khớp nhiều artifact.
      Tiếp: gộp PR số bản → thẻ `v26.12.3102` → 👤 duyệt một lần ở `release` → kiểm bản nháp (job `ky-goi` chạy lần đầu với khoá thật) → 👤 Publish → chạy `website-deploy.yml` → phiếu WEB.
      Giữ `phien-ban-v2.json` ở 26.12.2701 (PLAN TM7b). CHƯA thử: bản dựng có #272 trên Windows thật, tự nhận ra đổi Wi-Fi khi không bấm gì, điện thoại Android thật.
      winget-pkgs#507314 còn mở. Dọn build: ~1 GB.
- [ ] **Khoá ký Android mới (ADR-0008, chủ dự án duyệt 26/12)**. Đã tạo khoá 26/12; #255 đã gộp (app ghim khoá theo tên gói); bản cầu nối là 26.12.2701.
      Thử máy ảo Android 14 + 16 với hai khoá: các ca của ứng dụng đạt (run 51964802617, 51968797102; kịch bản ở commit `d27e2731`; hộp thoại xin quyền
      có thể mất hơn 40 giây trên máy ảo, kịch bản chờ 60 giây). Bản sao mã hoá
      `lotus-share-khoa-android-2026.age` ở OneDrive chủ dự án, thư mục `Lotus Share` (đang đầy, nên thêm bản thứ hai). Thứ tự: phát hành bản cầu nối (ký khoá cũ qua `ky-android`) → nạp khoá vào `release` (xong 30/12) → gộp #254 kèm Android B (xong 31/12) và phát hành 26.12.3102 → 👤 xoá `ky-android`. MUST NOT xoá `ky-android` trước khi 26.12.3102 đã công bố và chạy ổn.
- [ ] BẢN KẾ (chủ dự án giao 25/12, phiếu HD-0278 gửi phiên điều phối): mỗi bản chỉ duyệt MỘT lần ở `release`. Job Android dựng APK chưa ký, không khai Environment;
      một job ký `environment: release` chạy sau mọi job dựng: `apksigner` ký APK rồi `ky_mo_ta_goi.py` ký mô tả gói, mỗi secret chỉ vào đúng bước. Không gộp
      thẳng `ky-android` khi khoá còn ở job dựng (Gradle/pub thấy được cả khoá updater). Mã đã gộp ở #254 (31/12); áp dụng lần đầu ở 26.12.3102, đóng mục này khi bản đó công bố. Không làm khi còn bản nháp chờ Publish.
- [x] Rà opus #254 (có từ trước PR): ở `publish`, artifact của job khác có thể đè tệp không phải APK (vd. bộ cài Windows) vì gộp chung `dist`. Cập nhật một chạm từ chối do
      lệch mã băm, người tải tay thì không được bảo vệ. Sửa 30/12 trong #254: `tools/gop_goi.py` chỉ nhận đúng tên tệp của từng artifact và đối chiếu cỡ, SHA-256 với mô tả đã ký.
- [x] BẢN KẾ (thử Android máy ảo 25/12): lượt dò đầu sau khi khởi động đôi lúc không thấy gì (run 51771407712, 51772703636). Sửa 26/12: lượt quét tới
      trước khi khám phá khởi động xong bị bỏ qua, nhất là khi chia sẻ tệp mở thẳng tab Gửi; quét ngay sau đổi mạng thì chạy trên bản đang đóng, mất
      kết quả. Nay lượt quét chờ tối đa 10 giây (`discovery.dart`). Còn: đo lặp lại trên máy ảo ở bản phát hành kế.
- [x] BẢN KẾ (rà opus #241): Windows nhận ra bản đang chạy cả khi máy chủ đã dừng, và khi mở hai lần gần như cùng lúc (`windows_single_instance.dart`: tên
      `Local\` theo vân tay chứng chỉ + đánh dấu cửa sổ). Thử Windows thật 25/12: 5/5 ca đạt, 26.12.2502 trượt 2 ca. Còn thử ở bản phát hành kế: cập nhật một chạm,
      cửa sổ lên trước mặt khi người dùng tự bấm biểu tượng (mở bằng script thì Windows không cho giành tiêu điểm).
- [x] BẢN KẾ (26/12): khoá dừng cả việc chạy ngoài lớp phủ theo APP_INTEGRITY 2.2.1 (`app_lock.dart`, `appLockProvider`): phiên gửi/nhận, cổng nhận tệp,
      khám phá thiết bị, chia sẻ, kéo thả, dán, mở kèm tệp, bộ chọn tệp; kiểm bản kê đã lưu trước khi mở cổng. Test `app_lock_test.dart`,
      `discovery_lifecycle_test.dart`. Còn thử ở bản phát hành kế trên máy thật: chia sẻ vào ứng dụng đang khoá (Android), cổng UDP 53420 đóng (Windows).
- [x] BẢN KẾ (ADR-0004 mục 2.9, 25/12): ứng dụng đọc bản kê chung có chữ ký (`update/versions.rs`), lưu bản gần nhất, kiểm lại sau 30 phút ở nền/6 giờ
      (`update_gate.dart`); đang truyền tệp thì chờ xong mới khoá; máy chủ bị khoá thì không trang nào bật lại được. Bỏ `toiThieu` ở ứng dụng. Còn thử ở bản
      phát hành kế: Windows + Android thật, để app chạy qua lúc nâng bản kê.
- [x] BẢN KẾ (TM7b Android A, 26/12, #251 đã gộp): bản cầu nối Android nhận gói tên mới `com.tsumind.lotusshare` (ADR-0004 mục 2.10; khoá riêng từ #255). Thử máy ảo
      Android 14 + 16 ĐẠT 26/12, kèm sửa #253 (`docs/PLAN.md` TM7b). Kịch bản thử dùng lại cho Android B: commit `9e4644c5` (nhánh tạm đã xoá, lấy bằng
      `git fetch origin 9e4644c5ea5183b90d6a225f936cb19b6b67506c`; tệp `tam_android.py`, `tam_va.py`, `tam-android.yml`). Bản thử ký khoá tạm, tải gói từ
      máy chủ thử; chưa thử trên điện thoại thật. Android B chỉ làm sau khi bản kế đã phát hành.
- [ ] Điểm thấp từ lượt rà bản kê có chữ ký (opus 26/12): khoá từ bản đệm lúc chưa có mạng thì không tải lại bản kê tới khi mở lại app; đặt lại chứng chỉ ở
      trang gỡ lỗi phải khởi động lại máy chủ + khám phá; test cho `declineNewSessions`, khoá lúc máy chủ đang khởi động, modal dựng lại theo phiên bản.
- [ ] Bản phát hành kế, thử trên bản release thật: `OnChangedObserver` (đổi danh sách mạng, dừng máy chủ có hiệu lực ngay).
- [x] CLI `send --to <IP>` báo "Không tìm thấy thiết bị nhận" khi máy nhận trả lời chậm hơn 500 ms (lộ ra ở lượt thử iPhone giả lập của #276).
      Nay chưa thấy máy thì dò địa chỉ đó thêm một lần, chờ tối đa 5 giây. Đo với máy nhận chậm 0,9 giây: bản cũ trượt, bản mới gửi được.
- [x] Android: chia sẻ tệp từ ứng dụng khác khi ứng dụng đang mở sẵn thì không tự tìm thấy máy nhận (26.12.2502, 26.12.2701). Nguyên nhân: nhận tệp chia sẻ
      không khởi động lượt quét nào (nhật ký run 52692796023); mở từ trạng thái tắt thì vẫn thấy. Sửa 30/12 (`init.dart`, `scan_facade.dart`): máy ảo API 34
      đạt 4/4, thấy sau 4 giây (run 52719525423, khoá ký tạm).
      Kịch bản thử ở commit `38e7fa13` (nhánh tạm đã xoá). Còn thử trên điện thoại thật ở bản kế.
- [ ] Khoá định kỳ cắt ngang lượt tải qua liên kết web (rà opus 25/12): thêm sự kiện kết thúc lượt tải web từ lõi Rust rồi tính vào `transferProgress`.
- [ ] CLI còn đọc `phien-ban-v2.json` chưa ký: chuyển sang bản kê chung cùng lúc quyết định CLI có khoá khi có bản mới không (ADR-0004 mục 2.9).
- [ ] AppImage và tar.gz Linux không kèm `libGLESv2.so.2` (bản 26.11.1901 cũng vậy): máy thiếu gói `libgles2` thì ứng dụng dừng ngay khi mở. Gói APT/RPM
      khai thêm từ 26.12.2502 (`packaging/package.json`). Còn: đưa vào AppImage, ghi ở trang Hướng dẫn cho tar.gz.
- [ ] Điểm thấp từ lượt rà #232 (làm cùng kiểm định kỳ SEC3/INT1): giữ `UpdateFlow` ngoài widget để modal dựng lại không mất lượt tải; (cờ khoá
      `startServer`, chờ truyền xong, test cổng → modal: xong 25/12);
      đo lại host cũ rồi sửa câu miễn trừ 301 của `/tai-ve/`, `/tai/*` ở `CAP-NHAT-BAT-BUOC.md` mục 1.
- [ ] Phiếu HD-0261 (gửi phiên điều phối 24/12): rà quy ước bắt buộc cập nhật + chặn khi bị can thiệp/công cụ thứ ba/chế độ nhà phát triển. Chờ ADR; tới lúc
      đó KHÔNG tự thêm mã chặn.
- [x] Dependabot 24/12 (#227 ĐÃ GỘP, rà opus lượt 2 ĐẠT): gom #218-#221, #223 vào một PR của máy; HOÃN MAJOR có luật bỏ qua kèm lý do:
      #222 `walkdir` 3 (viết lại toàn bộ, mới ra), #224 `system_date_time_format` 2 (gói Linux phải khớp bản ICU); `cooldown` 3 ngày. Rà sâu
      17:33 còn 1 vi phạm = Pillow GHSA-rr9w-vmjp-9cg9, chưa có bản vá, lý do ở THREAT_MODEL mục 3.
      Rà opus bắt rustls 0.23.48 đổi mặc định nhóm khoá ⇒ ghim `kx_groups` trong `tls_provider()` + test, sửa đặc tả v2 và ADR-0005;
      phiếu HD-0259 gửi tsufiles; AKB LES-20261224-2003-a8a4.
- [ ] `server/Dockerfile`: đã dựng trên `rust:1.100-bookworm`, cùng glibc với ảnh chạy; còn dựng thử. Trước 31/01/2027 xem lại `walkdir` 3 (vá đua symlink).
- [ ] Việc nhỏ từ lượt rà #216: đã gỡ khối `tray_manager_plugin` chết và nâng `flutter: ^3.47.0`. Còn: bỏ `newDsl=false`/`builtInKotlin=false` trước AGP 10;
      nay giữ theo mẫu của Flutter 3.50.
- [ ] Phiếu mở mới 23/12: HD-0243 (đã đóng), HD-0245 (đã đóng), HD-0248 (gỡ GitHub khỏi trang, hạn 31/01/2027).
      HD-0227 hết hiệu lực (ADR-0047 gỡ hẳn ủng hộ, #214). HD-0233/0234/0235 đi cùng HD-0148.
- [x] **Phiếu HD-0222 XONG 25/12, bản vá đã ra ở 26.12.2502** (ĐÃ VÁ #201; 24/12 thêm workflow theo dõi + vá lộ PIN trong lỗi + giới hạn tin nhắn, #217, workflow chạy thật xanh run 51572696471; xem mục Kết quả của phiếu): rà 10 advisory đã công bố của LocalSend với mã còn giữ (vá hoặc ghi
      "không ảnh hưởng: <lý do>"; mức cao chạm mã còn giữ ⇒ vá + phát hành theo `SECURITY.md`), rồi áp workflow theo dõi advisory (cần đồng bộ
      quy ước >= 13.100.0). Làm TRƯỚC trang Ủng hộ website và TRƯỚC bản phát hành kế. `logs/handover/20261216_HD-0222_*.md`.
- [x] **Phiên 09/12/2026**: XD-0035 - chủ dự án chốt danh tính commit agent `Tsu MIND <291851597+tsumind-tsudev@users.noreply.github.com>`
      (đặt trong `.git/config` repo) + cho phép `rebase --exec 'git commit --amend --reset-author'` + `push --force-with-lease` trên NHÁNH
      TÍNH NĂNG (không `main`). Đã gộp #142 → #140 → #141. Phiếu CT0, UT1, KN5R, RQ1, HD-0041 ĐÓNG. RQ1: dismiss có lý do Scorecard
      Maintained/Vulnerabilities + Dependabot `rsa` (THREAT_MODEL mục 3); gitleaks/tsuguard lịch sử = khoá thử upstream + giá trị giữ chỗ.
- [x] **NN1b XONG 09/12** (mỗi PR rà độc lập opus ĐẠT): #143 cấm unsafe (dựng thử Android run 48122813031 xanh), #144 cargo-deny,
      #145 `--fatal-infos`, #146 TS strictest + `wrangler` 4.171.1, #147 mypy --strict, #148 bảng thuật toán, #149 fuzz, #151 clippy CLI;
      PR này (#150) gộp sau cùng. Còn: crate `server` 10 cảnh báo clippy cũ (chưa bật trong CI); cổng `git grep 'allow(unsafe_code)'` chỉ cho
      `android_fd.rs` (góp ý rà #143, đề xuất cho `check-standards`); Scorecard `Fuzzing` tự đóng khi quét lại.
- [x] **Rà sâu 09/12** (HD-0061, `logs/RA_QUET.md` 6 vi phạm): gộp #152 Pillow 13 (rà opus ĐẠT); dismiss Dependabot #57 `rsa` fuzz
      (cùng lý do #12/#13); PR `chore/ra-quet-09-12`: `.gitleaksignore` + `.tsuguard.toml` (khoá PEM thử + `APP_PASSWORD` giữ chỗ của mã gốc,
      đã kiểm không in giá trị), `.cargo/audit.toml` trùng `deny.toml`, serde 1.0.229 bị yank -> 1.0.230. Còn: #123/#125 MAJOR, Scorecard
      Code-Review/Branch-Protection (không dismiss, THREAT_MODEL mục 3). KN-0042 ĐÓNG.
- [x] **NN1c 09/12** (PR `feat/nn1c-website`): khối Nền tảng (Có Windows/Android/Linux; macOS, iOS tạm dừng - ADR-0009) + lệnh Scoop
      có nút Chép, Câu hỏi thường gặp, `/privacy` + `/terms` riêng (chân trang trỏ về đây), JSON-LD, không `hreflang` (ADR-0021); LCP
      di động 1,4-2,0 s (bỏ `lazy` ảnh hero Sáng). Gộp #154 (rà opus lượt 2 ĐẠT: sửa Android 7.0 - minSdk 24, "mặc định HTTPS"); deploy
      08:54 UTC, `tsumind-infra/scripts/check-hosts.sh lotus` ĐẠT; phiếu WEB-0014 ở `~/projects/tsudev/logs/handover/` + đã nhắn.
- [x] **Phiếu `20261125-BQ1`** (chủ dự án nhắc lại 10/12, CHỐT "Đủ theo BQ1"): trang Bản quyền website = tác giả TsuMIND + đồng tác giả
      repo gốc + contributors cả hai repo (script REST + JSON trong repo, Action hằng tuần mở PR) + danh sách phiên bản + dòng
      `Tác giả: TsuMIND + N người đóng góp`; sửa AGENTS.md B.4/B.5 cùng PR. Chi tiết trong phiếu mục Kết quả.
      10/12: làm xong trên nhánh `feat/bq1-ban-quyen` (N = 250; script `website/scripts/ban-quyen-github.mjs`, workflow `ban-quyen.yml`).
      Chạy lại cục bộ: `cd website && GITHUB_TOKEN=$(gh auth token --user tsumind-tsudev) npm run chup:ban-quyen`.
      Gộp #166, deploy ĐẠT; phiếu ĐÓNG. Lệch số tsumind.com 240 ≠ 250 ⇒ phiếu LO-0032 (repo tsudev). Workflow `ban-quyen.yml` CHỈ KIỂM
      (10/12: commit của github-actions[bot] bị `duyet-pr.py` chặn, PR #168 đóng): lệch ⇒ issue nhãn `ban-quyen`; agent thấy issue mở ⇒
      `cd website && GITHUB_TOKEN=$(gh auth token --user tsumind-tsudev) npm run chup:ban-quyen` + PR, gộp xong đóng issue.
- [x] **Phiếu HD-0101** (10/12, bộ quy ước 13.73.0, ADR-0030): gỡ hẳn TsuMIND Pro + modal xác nhận trước khi mở liên kết ra ngoài app;
      gộp vào lần phát hành kế (cùng HD-0068, HD-0080). Chi tiết `logs/handover/20261210_HD-0101_go-pro-va-modal-ngoai-app.md`.
- [ ] 👤 `forkPrivacyUrl` (`app/lib/config/fork_config.dart`, vùng chủ dự án) đang mở `tsumind.com/privacy`; đề xuất trỏ
      `lotus.tsumind.com/privacy/` (trang riêng mới, có bảng kết nối mạng của app) - chờ chủ dự án duyệt.
- [x] Dependabot 09/12: Dependabot không phản hồi `@dependabot rebase/recreate` từ ~08:00 UTC ⇒ máy mở PR thay, chép nguyên văn diff bot
      (rà opus ĐẠT trên PR bot): #156 `qrcode` 0.15 (thay #123), #157 Pillow 13 (thay #152), #158 `flex_color_picker` 4.0 (thay #125) - đã
      gộp, PR bot đóng. Lock #158 kéo `test` 1.32 vẫn xanh ⇒ luật `ignore test >=1.32` trong `.github/dependabot.yml` có thể đã lỗi thời
      (xem lại khi rà Dependabot kế).
- [ ] **TM7b đang làm** (09/12): #160 ĐÃ GỘP (Windows `CompanyName` -> `TsuMIND`, Linux/macOS/iOS giữ ID, test định danh; rà opus
      ĐẠT). 👤 chủ dự án chọn đổi Android `applicationId` -> `com.tsumind.lotusshare` và ủy quyền agent tự chọn giải pháp cập nhật ⇒
      **Phase kế: CN2** (cập nhật một chạm + vị trí `TsuMIND`, `docs/PLAN.md`), rồi Android A -> phát hành -> Android B -> B10.
      Phiếu KN-0049 gửi bộ quy ước (đã nhận: nâng cổng chặn phát hành 2.7 + INSTALL_LOCATIONS, quét toàn hệ). AKB `LES-20261209-1912-9adf`.
      👤 CN2 cần chủ dự án tạo khoá ký mô tả gói (2.7.1) - agent không tạo khoá ký.
- [ ] **CN2 đang làm** (09/12): thiết kế ADR-0004 + THREAT_MODEL 2.5 + `scripts/tao-khoa-updater.sh` (PR `docs/cn2-thiet-ke`). 👤 Chủ dự án
      chạy `./scripts/tao-khoa-updater.sh` trong terminal thật (tạo Environment `release` + secret `LOTUS_UPDATER_KEY`, ghi khoá công khai
      vào `data/updater/jwks.json`), rồi báo agent ghim khoá. Bước kế: lõi Rust `packages/core/src/update/`.
      09/12: #162 gộp; khoá `lotus-share-updater-2026` ĐÃ TẠO (Environment `release`: thẻ `v*`, người duyệt, `can_admins_bypass=false`;
      không sao lưu). HD-0068 hạn 23/12.
      09/12 (nhánh `feat/cn2-loi-update`): lõi Rust `packages/core/src/update/` + cầu nối `api/update.rs`, khoá ghim có test chặn lệch; chưa
      chỗ nào trong app/CLI gọi. Bước kế: job ký mô tả gói trong `release-lotus.yml` (9 đích `Target::ALL`). Codegen FRB phải đúng 2.12.0
      (`~/.cache/frb-2.12.0/bin/`; bản trong `~/.cargo/bin` là 2.13.0). Flutter 3.47.9 ở `~/.local/share/flutter-sdk/bin` (thư mục con `3.47.9/`
      ghi trong CLAUDE.md/AGENTS.md không tồn tại). `flutter pub get` bằng bản ghim hạ 4 gói trong `pubspec.lock` (lock #158) - đừng commit lẫn.
      Phiếu HD-0080 (CI nâng bản kê, 13.71.0) MỞ: làm cùng HD-0068 trước bản phát hành kế.
      10/12 (nhánh `feat/cn2-ky-mo-ta-goi`): job `ky-mo-ta-goi` (Environment `release`) + `tools/ky_mo_ta_goi.py` + test; đích chung
      `data/updater/dich.json`; mẫu chéo Python↔Rust (`packages/core/src/update/mau/`). Bước kế CN2: Windows Inno theo người dùng + HD-0068.
      10/12 (nhánh `feat/cn2-inno-theo-nguoi-dung`): Inno theo người dùng `{userpf}\TsuMIND\Lotus Share` + bước chuyển bản cũ (job CI `inno`
      cài thật 4 ca), `app-integrity.json`, cổng `scripts/cong-cai-dat.sh` trong `release-lotus.yml`, sync 13.74.0; HD-0068 ĐÓNG; phiếu gửi
      LO-0033 (bộ quy ước: thiếu `check-install-update.sh` trong gói đồng bộ), HD-0135 (tsufiles: thư mục cài mới). #170 vá css-what (RQ).
      #171 ĐÃ GỘP (job CI `inno` cài thật 5 ca ĐẠT; rà opus lượt 2 ĐẠT); AKB `LES-20261210-1343-a1cb`; đã nhắn tsufiles + bộ quy ước.
      Bước kế CN2: dữ liệu `%APPDATA%\TsuMIND\Lotus Share` (chép lần đầu) hoặc Android APK.
      Đo 10/12: chưa có biến SignPath/`APPLE_TEAM_ID` (gh variable list rỗng); winget #478033 vẫn MỞ (cập nhật cuối 21/11); bản mới nhất
      v26.11.1901; không còn upstream (B.5). Apple/macOS/iOS DỪNG theo ADR-0009 ⇒ không làm phần B kế hoạch ký mã.
      10/12 (#173 + nhánh `feat/cn2-du-lieu-tsumind`): rà sâu còn 1 vi phạm (lượt Dependabot Updates cũ, lý do ở THREAT_MODEL mục 3);
      dữ liệu Windows chuyển `%APPDATA%\TsuMIND\Lotus Share` (chép lần đầu, giữ chỗ cũ tới TM11). Email commit là noreply của
      `nguyentrangtinhsu` (ADR-0032, phiên điều phối xác nhận; dòng `[6.3.1]` đầu phiên là báo nhầm tới khi áp lại hook).
      Bước kế CN2: Android APK, rồi modal cập nhật (Windows + Android).
      15/12: #175 ĐÃ GỘP (cài APK qua `PackageInstaller`; rà opus 2 lượt - lượt 1 bắt receiver lộ dưới Android 13, đua luồng, versionCode
      APK phổ thông; lượt 2 ĐẠT). `versionCode` = build×10 + ABI cho MỌI APK; máy cài APK tách ABI 26.11.1901 (261119013) KHÔNG bao giờ thấy
      bản mới/bị khoá bởi `toiThieu` (mã cũ so build 9 chữ số) ⇒ ghi chú phát hành + website phải dặn tải tay bản kế. Rà sâu 15/12: 1 vi phạm cũ
      (Dependabot 48475129598, đã có lý do THREAT_MODEL mục 3).
      **Bước kế (phiên sau): MỘT PR đồng bộ quy ước bản mới nhất (>= v13.95.0)** gom phiếu MỞ: LO-0033 (bỏ `scripts/cong-cai-dat.sh`, gọi
      `.standards/scripts/check-install-update.sh`, hạn 23/12), HD-0148 (giao diện kính nhẹ), HD-0158 (logo trọn vẹn), HD-0180 (ẩn nền tảng
      đã dừng, `check-nen-tang-dung.py --cho-phep linux`), HD-0203 (modal không che phần mềm khác), HD-0211 (cổng `--kiem-da-noi`), HD-0214
      (tự mở lại sau cập nhật), KN-0059 (rustls `aws-lc-rs` - trước khi gộp Dependabot rustls >= 0.23.48), KN-0061 (ghi nhận). Rồi modal CN2.
      15/12 (nhánh `chore/sync-quy-uoc-13.95`): đồng bộ 13.95.2 + LO-0033, HD-0211 phần CI, HD-0180, HD-0158 cổng, HD-0148 token; KN-0061 ĐÓNG
      (phát hiện `chan-doan-mang.ps1` RunAs tệp người dùng ghi được - việc riêng trong PLAN). Gửi XD-0067 (bản kê chung: Environment
      `versions` + bí mật + mục `lotus-share`; `--kiem-da-noi` TRƯỢT tới khi xong ⇒ CHẶN phát hành) + WEB-0040 ở `~/projects/tsudev/logs/handover/`.
      Còn MỞ chờ modal CN2: HD-0148 (giao diện), HD-0203, HD-0211 (modal không chính thức + thử máy), HD-0214. HD-0180 chờ ảnh chụp sau deploy.
      #178 ĐÃ GỘP 15/12 (16/16 xanh, rà opus ĐẠT), deploy website ĐẠT; HD-0180 ĐÓNG (ảnh chụp ở `~/.cache/lotus-tmp/anh-hd0180/`).
      Đã nhắn phiên website chính (tsudev) về XD-0067 + WEB-0040; phiên điều phối bộ quy ước không đang chạy - nhắc khi gặp.
      **Bước kế**: PR KN-0059 - khảo sát xong: 6 chỗ gọi `rustls::crypto::ring::default_provider()` (`packages/core/src/http/client/mod.rs:208`,
      `client/v2.rs:52`, `client/server_cert_verifier.rs:169`, `http/server/mod.rs:228`, `update/mod.rs:514`, `cli/src/update_check.rs:104`);
      Cargo: rustls/tokio-rustls feature `ring`, rcgen `ring`. Cần: feature `aws_lc_rs` + `prefer-post-quantum`, rcgen `aws_lc_rs`, kiểm
      `deny.toml` (giấy phép ISC/OpenSSL của aws-lc), dựng thử MỌI đích qua `release-lotus.yml` chạy tay (aws-lc-sys trên Android armv7/x86_64,
      Windows ARM64), test tương thích TsuFiles (đặc tả `docs/GIAO-THUC-LOTUS-V2.md`), ADR repo. Rồi modal CN2. 👤 ảnh gốc logo >= 1024 px (HD-0158).
      15/12: #180 ĐÃ GỘP (chủ dự án yêu cầu: logo tab Nhận đứng yên, hiệu ứng ngoài logo `lotus_logo_halo.dart`; rà opus ĐẠT, 5 góp ý đã sửa).
      15/12: PR #181 KN-0059 (aws-lc-rs + hậu lượng tử, ADR-0005; dựng mọi đích run 49501200965 xanh; rà opus ĐẠT, đã sửa: lối vào WebRTC
      cài provider mặc định, tài liệu `ring` còn sót, fuzz lock). **Bước kế CN2: modal cập nhật** (Windows + Android, HD-0203/0211/0214/0148).
      15/12 (nhánh `feat/cn2-modal-cap-nhat`): modal cập nhật một chạm - Windows Inno (lõi tự chạy bộ cài khi còn giữ handle, `/MOLAI=1` tự mở
      lại, Inno chống hạ cấp lần hai), Scoop (lệnh hằng), Android (kết quả cài về `UpdateStatusActivity` + `Relaunch.kt`, bỏ receiver động +
      quyền `UPDATE_STATUS`); HD-0203 + HD-0214 xong, `silent_update: true`. 👤 thử máy thật Windows + Android (cập nhật từ N-1) ⇒ điền
      `update_gate.relaunch.device_check`. Còn trong CN2: CLI `update`, HD-0211 (modal không chính thức), HD-0148, `network-egress.json` (NB1R,
      19 vi phạm cũ), bảng 3 thư mục ARCHITECTURE, bản kê chung (XD-0067).
      15/12 XD-0067: Environment `versions` + `TSU_VERSIONS_TOKEN` đã có, máy chủ bản kê đã nhận mục lotus-share. CHỜ phiên điều phối báo
      `dat-versions-env.sh --kiem` ĐẠT ⇒ đặt biến `PHAT_HANH_SAN_SANG=true`, chạy tay `Kenh phat hanh` `version=26.11.1901`, rồi `--kiem-da-noi`.
      15/12 XD-0067 XONG: biến đặt, `Kenh phat hanh` 26.11.1901 xanh (run 49532846135), `--kiem-da-noi` ĐẠT; winget còn LƯU Ý (#478033).
      15/12 PR #182: rà opus lượt 1 CHƯA ĐẠT (A1 BAL phía bên tạo, A2 tự mở lại) ⇒ sửa + đo máy ảo Android 16 (màn xác nhận hiện, tự mở lại
      bị `BAL_BLOCK` ⇒ thông báo "chạm để mở lại", xin quyền thông báo trước khi cài); lượt 2 ĐẠT; dựng mọi đích run 49541779820 xanh.
      Phiếu gửi LO-0041 (bộ quy ước + tsuscan: bảng 2.7.2 dòng Android sai). AKB ISS-20261215-1937-336c, LES-20261215-1743-d8a7.
      #182 ĐÃ GỘP 15/12 (16/16 xanh, rà opus lượt 2 ĐẠT). LO-0041 ĐÓNG phía bộ quy ước (v13.96.1, APP_INTEGRITY 2.12.1 mục 2.7.2).
      **Bước kế CN2**: HD-0211 (modal "Phiên bản không chính thức" Android so chứng thư APK + `unofficial_test`), CLI `lotus-share-cli update`,
      `network-egress.json` (NB1R, 19 vi phạm), HD-0148, bảng 3 thư mục ARCHITECTURE; đồng bộ quy ước >= 13.96.1 (KN-0062). 👤 thử máy thật
      Windows + Android (cập nhật từ N-1; Android chưa cấp quyền thông báo) ⇒ điền `update_gate.relaunch.device_check`.
      15/12 (nhánh `feat/cn2-ban-khong-chinh-thuc`): HD-0211 Android - modal "Phiên bản không chính thức" (so chứng thư APK với vân tay ghim,
      chỉ bản release, không đọc được ⇒ modal, dừng máy chủ nhận tệp; nút Tải bản chính thức + Xuất dữ liệu); modal khoá "Cần cập nhật" thêm
      Xuất dữ liệu (APP_INTEGRITY I6); `unofficial_test` = `app/test/widget/unofficial_dialog_test.dart`. Windows chờ ký Authenticode.
      👤 thử máy: cài APK tự ký khác khoá ⇒ thấy modal. **Bước kế CN2**: CLI `update`, `network-egress.json`, HD-0148, bảng 3 thư mục.
      #185 ĐÃ GỘP 15/12 (16/16 xanh, rà opus ĐẠT; góp ý Play App Signing ghi ở PLAN CN2). **Bước kế CN2**: CLI `lotus-share-cli update`
      (PR riêng), rồi `network-egress.json` (NB1R), HD-0148, bảng 3 thư mục ARCHITECTURE.
- [ ] **CN2 - bước kế** (16/12): #187 HD-0217 ĐÃ GỘP, website đã deploy. CLI `lotus-share-cli update` ĐÃ GỘP #188
      (`cli/src/self_update.rs`; test đạt trên Linux và Windows thật; N-1 -> N chờ bản phát hành đầu có mô tả gói ký). Bước kế:
      `network-egress.json` (NB1R, 19 vi phạm cũ), huy hiệu `update_gate.badge`, HD-0148, KN-0061, bảng 3 thư mục ARCHITECTURE.
      Dựng test Windows trên máy: `PATH=/usr/lib/llvm-21/bin:$PATH cargo xwin test --no-run --target x86_64-pc-windows-msvc -p localsend-cli`.
      16/12: `network-egress.json` XONG (nhánh `feat/cn2-network-egress`, cổng 5f ĐẠT 0 vi phạm; rà sâu RQ 0 vi phạm). Bước kế: huy hiệu
      `update_gate.badge`, HD-0148, KN-0061, bảng 3 thư mục ARCHITECTURE; NB1R còn test chế độ máy bay + đo proxy.
      16/12: huy hiệu `update_gate.badge` XONG (nhánh `feat/cn2-huy-hieu-ban-cu`, `ganDay` trong `phien-ban.json`). Bước kế: đồng bộ
      quy ước 13.99.0 (đã có thẻ) ⇒ HD-0220 + bổ sung KN-0063 (dò `packageInstaller.mySessions` lúc khởi động, bọc `abandon()`), HD-0148,
      KN-0061, bảng 3 thư mục ARCHITECTURE.
      #190 ĐÃ GỘP. 16/12 nhận phiếu KN-0063 (làm ngay, nhánh `fix/kn0063-commit-khi-resumed`) + HD-0220 (gỡ liên kết GitHub, sau đồng bộ 13.99.0).
      16/12: #191 KN-0063 + #192 huy hiệu ĐÃ GỘP. Đồng bộ quy ước 13.99.1 + HD-0220 XONG (nhánh `chore/sync-13.99-hd0220`, cổng
      `check-lien-ket-github.py` ĐẠT). Bước kế CN2: HD-0148 (nút gradient, kính mờ), KN-0061, bảng 3 thư mục ARCHITECTURE; 👤 thử máy.
      16/12: KN-0061 + bảng 3 thư mục XONG (nhánh `fix/kn0061-chan-doan-mang-noi-dong`, #194 ĐÃ GỘP, gồm `cmd_helper.dart`). HD-0148 CHỜ phiếu XD-0073/XD-0074
      (`tsumind-ui-flutter`: widget HD-0138 + PR #40 gỡ `http`). Nâng quyền bộ cài + `wf` + ca 8 bộ cài: nhánh
      `fix/cn2-inno-nang-quyen-ca-thu`. NB1R phần CLI xong
      (`tools/do_mang_ngoai.py`, nhánh `test/cn2-che-do-may-bay`). CN2 hết việc agent tự làm được, còn lại đều chờ. Chờ: XD-0067 (bản kê chung); 👤 thử máy, ảnh gốc logo >= 1024 px.
      16/12 (phiên 3): #198 ĐÃ GỘP (bộ cài chờ trình gỡ bản cũ xoá xong khoá Run - đóng rủi ro rà #196; đồng bộ 13.99.2; bản chụp bản quyền,
      issue #176 đóng). XD-0067 đã xong từ 15/12 (`--kiem-da-noi` ĐẠT). HD-0101 (modal ngoài app + Ủng hộ, ADR-0006): #199 ĐÃ GỘP (rà opus ĐẠT,
      5 điểm thấp đã sửa). **Bước kế**: trang `/ung-ho/` website sản phẩm đang tự hiện VietQR/số tài khoản ⇒ đổi thành liên kết
      `tsumind.com/ung-ho?app=lotus` (HD-0101 mục website; vùng CODEOWNERS chủ dự án: `ung-ho.json`, `lib/ung-ho.ts`, `public/ung-ho/`,
      `tools/ung-ho/`, `.github/FUNDING.yml`) + phiếu WEB. Còn chờ: XD-0073/0074 (HD-0148), 👤 thử máy, ảnh logo >= 1024 px.
- [x] **Phiếu HD-0217.lotus-share** (15/12, nhánh `feat/hd0217-ma-goi`): đồng bộ 13.98.0, cổng `check-ma-goi.py` ĐẠT; winget
      `tsumind.LotusShare` 26.11.1901 = winget-pkgs#507314 (chỉ x64), #478033 đã đóng; README/website/`pkg.tsumind.com`; workflow bản kê
      nâng thêm `latest_pre` (HD-0212). Cổng mới nhắc: thiếu `update_gate.badge` (huy hiệu bản cũ, APP_INTEGRITY 2.6, hạn bản phát hành kế).
      (cũ) 10/12 (nhánh `feat/cn2-apk`): lớp cài APK qua `PackageInstaller` xong (analyze, 188 test, dựng APK debug đạt). Bước kế: PR đồng bộ
      quy ước v13.76.1+ (LO-0033: bỏ `scripts/cong-cai-dat.sh`, gọi `.standards/scripts/check-install-update.sh`, hạn 23/12; HD-0148 chuẩn
      giao diện cần 13.77.0), rồi modal cập nhật. `flutter build apk` tự thêm 2 cờ vào `app/android/gradle.properties` - đừng commit.
      Clippy crate cầu nối còn 12 lỗi cũ, không nằm trong CI.
- [ ] **Phase kế: TM7b** (`docs/PLAN.md`, phiếu `20261201-DL1`). Đầu TM7b: sync quy ước **v11.2.0** (ADR-0004: chạy
      `.standards/scripts/kiem-tai-khoan-may.sh` trước khi tự gộp; Dependabot vá/minor tự gộp có rào chắn, `qrcode` 0.15 vẫn MAJOR). TK1 đóng 02/12 (👤 đã xoá `lotus-share-cloudflare.env`);
      NN1 xong 02/12 (quy ước **v11.1.0**, `docs/ARCHITECTURE.md`). Sau đó: NN1b (THREAT_MODEL trước C1, forbid unsafe, fuzz,
      cảnh báo = lỗi), NN1c (website: FAQ, /privacy, /terms, giai đoạn, JSON-LD), LS1 phần C (chờ 👤 duyệt ADR-0002), SEC3.
- [ ] Dependabot 02/12: #120 #121 #122 #128 đã gộp (chủ dự án duyệt trong phiên); #123 `qrcode` 0.15 + #125 `flex_color_picker`
      4.0 (MAJOR) - mở PR nâng cấp riêng, đóng PR bot (AM1).
- [ ] **Phiếu `20261126-LS1`** - A (nút Dán), B (đổi mạng), LG4 (gỡ "Có gì mới" tự bật) XONG 02/12 (PR #129 tự merge theo
      ADR-0002, 15/15 check xanh), xem `docs/PLAN.md` Phase LS1). Còn: C1 QR kết nối nhanh (👤 duyệt thiết kế
      `docs/adr/0002-ls1-ket-noi-qr-cuc-bo.md` trước), C2 điểm phát cục bộ, 👤 thử thật đổi Wi-Fi Windows + Android.

- [ ] 👤 **Thử thật trước phát hành kế tiếp** (đã gộp 20/11, build thử trên main run ghi ở Đã hoàn thành): khay
      Windows (icon, chuột trái mở cửa sổ, chuột phải menu - #100), Khởi động cùng Windows bật/tắt (#104), Android nhận
      tệp lớn khi tắt màn hình (#106), xuất/nhập Sao lưu ra tệp trên Android (#107).
- [ ] 👤 GitGuardian sự cố 40268788 ("Generic Password", `scripts/apple/nhap-khoa.sh` dòng 7 ở commit 02ad20e): báo nhầm
      (chỉ kiểm biến môi trường, không có giá trị) - đánh dấu false positive trên dashboard. Mã đã viết lại.
- [ ] 👤 Gửi báo nhầm **26.11.1901** (đã đọc engine 19/11, phiếu `20261118-02` mục 7): mở
      `C:\Users\devng\Downloads\lotus-share-bao-nham-26111901\huong-dan.html` - (1) link Gmail soạn sẵn cho DeepInstinct
      (zip + CLI ARM64), bấm Gửi; (2) form SecureAge cho APEX (2 bộ cài trong cùng thư mục) - sandbox agent không vào được
      `uav.secureage.com`.
- [ ] 👤 Thử iPhone thật: `.ipa` không ký (run apple.yml 44472500679, gồm #89) ở
      `C:\Users\devng\Downloads\lotus-share-ios\Lotus-Share-26.11.1901-unsigned.ipa` (SHA-256 `672df4df...f288c`, khớp
      SHA256SUMS.txt cùng thư mục); làm theo `docs/vi/APPLE-IOS-MACOS.md` mục 2 (Sideloadly, 👤 đăng nhập Apple ID), ghi
      kết quả `logs/thu-thiet-bi/`.
- [ ] Bản major còn lại (Dependabot sẽ mở PR riêng từng gói nhờ `dependabot.yml` mới): tray_manager 0.9 (thử khay hệ
      thống 3 desktop), flutter_foreground_task 11 (KGP/SPM/UIScene, thử Android thật), device_info_plus 13,
      package_info_plus 10, network_info_plus 8, file_picker 13, dynamic_color 2, win32_registry 3; pasteboard (bỏ bản
      git vá, dependabot đang bỏ qua); test >= 1.32 (chờ nâng Flutter - test_api ghim); webrtc
      0.21 (viết lại API, task riêng); tokio-cron-scheduler 0.15 (chờ chrono-tz vá RUSTSEC-2026-0555).
- [ ] Báo nhầm antivirus 26.11.1801 + 26.11.1901: quét lại 19/11 12:25 UTC - Cylance đã gỡ; còn APEX + DeepInstinct
      (phiếu `20261118-02` mục 7). Quét lại lần nữa từ **22/11** (workflow tạm, cách ở mục 7); theo dõi thư trả lời ở
      dev.nguyentrangtinhsu@gmail.com.
- [ ] winget `tsumind.LotusShare`: theo dõi winget-pkgs#507314 (`license/cla` đã đạt; chờ pipeline rồi người duyệt cộng đồng). Khi gộp: chuyển `winget`
      từ `planned` sang `channels` trong `packaging/package.json`, deploy website (khối "Cài bằng lệnh" tự hiện lệnh), gửi phiếu `WEB` cho
      website chính (HD-0217). Bản phát hành đầu có Inno theo người dùng: manifest thêm `Scope: user` (AGENTS.md B.4).
- [ ] **Phát hành kế tiếp theo khuôn V1** (`v26.M.DDNN`, phiếu `logs/handover/20261117-V1_*` mục 6 - khảo sát đã xong):
      số build = `YYMDDNN`; AppImage + `.zsync` GIỮ tên cũ (AppImage đã cài dò `lotus-share-*-linux-x86-64.AppImage.zsync`);
      đổi cùng PR `packaging/package.json` tagRegex/assets, scoop-bucket checkver/autoupdate, homebrew-tap livecheck,
      bước `prepare` của `release-lotus.yml`, `phien-ban.json`. Kèm P1 phiếu P2: VirusTotal (workflow dùng chung
      `tsudev-org/.github`, chờ Sound Db phát hành thật kiểm mẫu).
- [ ] SignPath: bảng 6 ngưỡng ĐÃ soạn (phiếu 20261115-01, Kết quả 18/11): 0/6 đạt trọn, chưa nộp lại. Đo lại hằng
      tuần (lệnh ghi trong phiếu), chép dòng tổng vào mục 7 `~/projects/logs/handover/20261113-02_*`.
- [ ] **Thử thật 2.0.0-lotus.7** (đã phát hành 13/11/2026): mọi thiết bị cùng cài 2.0 (1.x không thấy 2.x). Windows cài
      `lotus.tsudev.com/tai/windows` (cài cho mọi người dùng, giữ dấu chọn tường lửa; bộ cài gỡ `tsudev-lotus` cũ) - lần
      đầu mở có tên thiết bị tiếng Việt mới, thấy cả Android lẫn laptop Linux; laptop Linux chạy
      `bash chan-doan-mang.sh` (trong tar.gz; `--sua` mở cổng 53420 ufw/firewalld). Hộp thoại cập nhật chỉ thử thật được
      khi phát hành build 66 (URL tệp phiên bản cố định trong ứng dụng). Chi tiết `docs/vi/KHAM-PHA-THIET-BI.md`.
- [ ] Phiếu cả hệ `~/projects/logs/handover/20261112-04_yeu-cau-bat-buoc-cap-nhat-he-sinh-thai.md`: theo dõi mục Kết quả.
- [ ] 👤 Quyết khóa `ITSAppUsesNonExemptEncryption` trước lần nộp App Store đầu: `false` hiện tại không có căn cứ (lõi tự
      mang `rustls`/`ring`); khuyến nghị bỏ khóa để App Store Connect hỏi - `docs/store/app-store.md` mục 4 (#89). Làm
      cùng: chuỗi xin quyền tiếng Anh cho macOS `Info.plist`. Ảnh iPad 13" đã có (#94).
- [ ] **Apple (iOS + macOS)** - PR #80 ĐÃ GỘP (`apple.yml` xanh: Simulator mở app tiếng Việt, macOS mở app; script ký
      viết sẵn, `docs/vi/APPLE-IOS-MACOS.md`, `docs/store/app-store.md`). Còn: 👤 thử iPhone thật bằng `.ipa` không ký (mục 2 tài liệu, ghi kết quả
      `logs/thu-thiet-bi/`); khi có Mac + Apple Developer (đầu 2027): làm mục 4 tài liệu - xin quyền multicast NGAY,
      ghim `APPLE_TEAM_ID_GHIM`, thử sandbox macOS trên Mac thật. Phiếu toàn hệ `~/projects/logs/handover/20261119-AP1_*`.
- [ ] **PRO1 + PRO2** (phiếu `logs/handover/20261119-PRO1_*` + `20261120-PRO2_*` - PRO2 thay phần giá: chỉ 490.000 ₫ /
      1 năm, không tự gia hạn, bỏ `thang`; nhắc gia hạn 7 ngày cuối + báo hết kỳ một lần bằng `ProRenewalNotice` của
      `tsudev_ui` v0.2.0; sync quy ước v4.0.0 cùng PR mã): lưu cục bộ mặc định, Pro chỉ đồng bộ
      danh sách thiết bị/cài đặt qua PRO-D; truyền LAN vẫn miễn phí, không relay internet. KHÔNG làm trước khi
      tsudev-standards v3.9.0 (PRO-A) + PRO-B/PRO-D sẵn sàng. Đo 20/11: tsudev#336 ĐÃ gộp (19/11 22:01 UTC), nhưng repo
      `tsudev-org/tsudev-ui-flutter` chưa tồn tại (gói `tsudev_ui`, PRO-C2) và chưa thấy `client_id` Lotus Share => chưa
      viết mã Pro (ADR-0001 mục 5). Đo lại 20/11 chiều: `tsudev_ui` v0.2.0 ĐÃ có (tag, gồm ProRenewal 7.6,
      `jwsForServer`, DPoP); còn thiếu `client_id` Lotus Share + thư viện Dart `tsusync` (repo chưa có pubspec) => chưa viết mã.
- [ ] `release-lotus.yml` bản DMG ad-hoc (khi `vars.APPLE_TEAM_ID` trống) vẫn ký lại `codesign --force --deep --sign -`
      => DMG người dùng tải về KHÔNG có entitlements/sandbox. Từ #109 gói Xcode ký đã hợp lệ (helper LaunchAtLogin sửa ở
      pbxproj) nên có thể bỏ bước ký lại; nhưng bật sandbox đổi hành vi bản đã phát hành (vùng chứa mới ở
      `~/Library/Containers/com.tsudev.lotusshare` => cài đặt/khóa TLS cũ ở `~/Library/Application Support` không tự
      sang) => cần thiết kế di trú hoặc chờ bản Developer ID; quyết cùng phát hành kế tiếp.
- [ ] Nâng `rsa` 0.9 -> 0.10 khi lõi upstream nâng (xóa chấp nhận RUSTSEC-2023-0071 trong `tools/osv_scan.py`).

## Đang thực hiện

| Task | Agent | Bắt đầu |
| --- | --- | --- |

## Đã hoàn thành (mới nhất trên cùng)

- 02/12/2026 **Phase TMD1 XONG**: chủ dự án tạo token dự án (`scripts/nhap-token-cloudflare.sh`); `scripts/deploy-website.sh`
  deploy (version `6ee90063`), custom domain `lotus.tsumind.com` + `lotus.tsudev.com`; `check-hosts.sh lotus` ĐẠT (200 như host
  cũ, chứng chỉ đạt, đủ header). Đường miễn 301 (`/phien-ban.json`, `/tai-ve/`, `/tai/*`, `/.well-known/security.txt`) chạy cả 2 host.
- 02/12/2026 **TMD1 đổi tên check bắt buộc** (0.6.3, chủ dự án uỷ quyền trong phiên): ruleset "Bảo vệ main" đổi
  `Cổng kiểm quy ước tsudev` -> `Quy ước`, `Website lotus.tsudev.com (build + kiểm tra)` -> `Website` (script điều phối
  `ruleset-check-rename.sh --ap`, đọc lại khớp), PR #131 merge; Dependabot được yêu cầu rebase, #119 update-branch (chưa
  merge - CODEOWNERS để chủ dự án). PR #133: `Website` thử lại khi API winget-pkgs trả 429. Không tạo được token Cloudflare
  dự án qua API (token điều phối không có quyền API Tokens) => deploy vẫn chờ 👤.
- 02/12/2026 **Phase TMD1 (phần mã)** - PR #130 tự merge theo ADR-0002 (mọi check xanh): `ten-mien.json` nguồn tên miền duy nhất,
  `wrangler.jsonc` khai 2 host + ghim `account_id`, `scripts/deploy-website.sh --kiem`, app/CLI đọc `phien-ban.json` host mới
  rồi dự phòng host cũ, đổi `tsudev.com` -> `tsumind.com` toàn repo (trừ `pkg.tsudev.com`). Danh sách miễn 301 ở phiếu TMD1 mục 5
  + phiếu điều phối CK3. Bài học: phiên khác đang dùng thư mục chung => làm trong worktree riêng (`~/projects/.wt-<việc>`).

- 01/12/2026 - **Phase TM7a** (phiếu TM7 B0-B7, TM7XR, ACC1R mục 2): sync quy ước v10.10.0; TsuDEV → TsuMIND ở chữ hiển thị
  app/website/tài liệu/gói; khoá i18n `lotus.*`; chân trang logo TsuMIND, og-image mới; cổng `check-naming` nghiêm trong CI
  (952 → 0 dòng ngoài `allowlist-legacy.txt`); token v10 (nền Sáng `#EEF1F5`). Giữ `CompanyName` TsuDEV (DL1). Lập `docs/PLAN.md`.
  **#126 tự merge theo ADR-0002** (15 check xanh); **đã deploy** lotus.tsudev.com Version `d475eb74` (kiểm production: title
  `Lotus Share | TsuMIND`, og:site_name, logo chân trang). Deploy dùng `XDG_CONFIG_HOME=~/.config/wrangler-tsudev` + ghim
  `CLOUDFLARE_ACCOUNT_ID` (chưa có token dự án). PR mở của tài khoản khác (dependabot #120-#125) + #119 CODEOWNERS: chờ chủ dự án.
- 21/11/2026 - **#114 + #115 gộp, đã deploy** lotus.tsudev.com (Version c00dff2e, kiểm production: `data-product`,
  hoạ tiết, bento, og-image khớp SHA-256). Phiếu `20261121-STD50` ĐÃ XỬ LÝ. **#115 bố cục** (phiếu `20261121-STD50` PR 2): trang chủ website
  `trinh-dien` (hero hai cột + ảnh chụp app thật Sáng/Tối, bento tính năng), hoạ tiết `canh-sen` một hình học cho web/
  app (tab Nhận)/og-image, sinh lại `og-image.png` theo màu bản sắc. Ảnh `logs/anh/20261121-STD50/pr2-*`.
- 21/11/2026 - **#114** bản sắc lotus theo tsudev-standards **v5.0.0** (phiếu `20261121-STD50` PR 1): sync quy ước,
  website dùng `tokens.css` + `products.css` với `data-product="lotus"` (tím cánh sen `#E47DFB`/`#A23DB8`), xoá
  `palette.css`; nút viên thuốc, tiêu đề Quicksand; app sinh màu/bo góc từ `.standards` (`tools/gen_product_tokens.py`,
  CI `--check`). Ảnh trước/sau `logs/anh/20261121-STD50/`. Mẹo máy WSL không sudo: clang/cmake cục bộ để `flutter test`
  / `flutter build linux` (AKB LES-20261121-1754-3444).
- 20/11/2026 (đo 07:32 UTC) - Không việc nào đủ điều kiện: winget-pkgs#478033 vẫn mở (REVIEW_REQUIRED); không có
  PR Dependabot; `tsudev-org/tsusync` chưa có thư viện Dart (không pubspec/.dart, chỉ `worker/`) và chưa thấy
  `client_id` Lotus Share => PRO1+PRO2 chưa viết mã; VirusTotal chờ 22/11; linux-packages không có run chờ duyệt,
  `catalog.json` đã `lotus-share 26.11.1901-1`.
- 20/11/2026 (chiều) - **APT/RPM lên `lotus-share 26.11.1901`**: chủ dự án ủy quyền agent xử lý linux-packages; theo lựa
  chọn của chủ dự án, Environment `packages` thêm người duyệt `tsudev-tsudev` + tắt `prevent_self_review` (ảnh chụp trước/
  sau `~/.cache/lotus-tmp/env-packages/`, chính sách nhánh `main` giữ nguyên). Đã kiểm workflow (SHA-256 Release, vân tay
  GPG, gpgv, cài thật) rồi duyệt run 44332608025: xanh, cài thật ubuntu amd64/arm64 đạt; `catalog.json` có deb/rpm
  26.11.1901-1. Run 44649543688 tự bỏ qua (kho đã mới). **#110** nhận phiếu PRO2.
- 20/11/2026 - **#109** `apple.yml` macOS chạy thử đúng gói Xcode ký ad-hoc kèm `Release.entitlements` (bỏ
  `codesign --force --deep --sign -`, mẫu qulythuchi#30); kiểm entitlements + thư mục Container lúc chạy. Lần đầu đỏ:
  `copy-helper-swiftpm.sh` (LaunchAtLogin-Legacy) ký helper bằng tên định danh mở rộng không có trong keychain, lỗi
  im lặng => `LaunchAtLoginHelper.app` chữ ký hỏng (đây là lý do cũ phải ký lại `--deep`). Sửa phase trong pbxproj:
  ký `-` khi ad-hoc, dừng build nếu script lỗi, kiểm chữ ký helper. Run 44673993748 xanh: Signature=adhoc, sandbox bật,
  ảnh chụp màn hình chính, không `INIT_ERROR` (hộp thoại Mạng cục bộ hiện tên `hosted-compute-` vì chạy thẳng tệp
  thực thi từ tiến trình máy chạy - không phải lỗi app). Đo đầu phiên: catalog vẫn 26.11.1801, winget#478033 vẫn mở,
  không có Dependabot, `tsudev-ui-flutter` 404 => PRO1 chưa đủ điều kiện; VirusTotal chờ 22/11.
- 20/11/2026 (đo nhanh) - `pkg.tsudev.com/catalog.json`: `lotus-share` vẫn 26.11.1801 (chờ 👤 duyệt linux-packages,
  xem hàng đợi). winget microsoft/winget-pkgs#478033 vẫn mở (Validation-Completed, New-Package, chưa có người duyệt).
  Không có PR Dependabot đang mở (#95/#96 đã đóng 19/11, thay bằng #100/#104/#106; dynamic_color 2 còn trong danh sách
  major). PRO1 chưa đủ điều kiện (thiếu `tsudev-ui-flutter`). Quét lại VirusTotal chờ tới 22/11.
- 20/11/2026 - **#100 gộp** tray_manager 0.8.3 (API nativeapi; sửa bundle Windows/Linux thiếu thư viện build hook
  `cnativeapi` - CMake `NATIVE_ASSETS_DIR` + cổng `tools/check_native_assets.py` trong 4 job desktop; khay Linux chạy
  thật trên WSLg: SNI + menu, bấm Thoát => thoát mã 0), đóng Dependabot #101 (0.9 cần Flutter 3.50). **#106 gộp**
  flutter_foreground_task 11.0.3 (build thử 44646837299 xanh, gồm APK). **#107 gộp** Sao lưu ra tệp.
  Bài học: `gh pr merge` lỗi rồi xóa nhánh = PR bị đóng (khôi phục bằng đẩy lại SHA + `gh pr reopen`); ruleset đòi
  nhánh cập nhật => gộp tuần tự bằng `--auto` + `gh pr update-branch`.
- 20/11/2026 - **#104 gộp** (thay Dependabot #102, đã đóng): cụm win32 6 - win32_registry 3 (viết lại
  `autostart_helper.dart`, đóng khóa registry), device/package/network_info_plus, file_picker 13, wakelock_plus 1.8.
  **#107** Sao lưu ra tệp miễn phí: JSON `lotus-share-backup` v1, không mang khóa/PIN/lưu nhanh, 8 test.
- 20/11/2026 - **#103 gộp**: sync quy ước v3.9.1 + `docs/adr/0001-pro1-luu-cuc-bo-pro-dong-bo.md` (kiểm kê: bản miễn phí đã đạt N2; Pro = đồng bộ yêu thích + cài đặt qua TsuDEV Sync). Phát hiện + sửa lỗi khay hệ thống của #100 bằng chạy thật bản build thử.

- 19/11/2026 (phiên lotus-share, khuya) - **VirusTotal**: workflow tạm `VT_API_KEY` (run 44523059222, nhánh đã xóa)
  đọc engine 26.11.1901 + quét lại 8 tệp: Cylance đã gỡ cờ mọi tệp; còn APEX (2 bộ cài 1901 + 1801) và DeepInstinct
  (zip/CLI ARM64, bộ cài 1801) - phiếu `20261118-02` mục 7. Nộp 1901: soạn sẵn ở `C:\Users\devng\Downloads\lotus-share-bao-nham-26111901\`
  (sandbox chặn `uav.secureage.com` => 👤 gửi). **#93** thay Dependabot #90/#91 (xem từng gói): freezed 4.0.1 +
  dart_mappable 4.10 + mockito 5.8.1 (đi cùng vì analyzer), sinh lại mã; không nâng test 1.32 (test_api ghim theo
  Flutter), pasteboard (git vá), tray_manager 0.9 / flutter_foreground_task 11 (major, PR riêng); dependabot.yml bỏ qua
  test >=1.32 + pasteboard. CI xanh 15/15 (macOS bị hủy vì không có máy chạy, chạy lại xanh). **#94** `apple.yml` chạy thử +
  chụp iPad Pro 13-inch (M5) giả lập, ảnh 2064x2752 đúng cỡ App Store, kiểm không sập/không `INIT_ERROR`.

- 19/11/2026 (phiên lotus-share kế tiếp, tối) - Tiếp phiên trước bị tắt giữa chừng. **#88** nâng phụ thuộc có chọn lọc
  thay Dependabot #82/#83 (đã đóng): dirs 7, lru 0.19, base64 0.23 + 11 gói pub minor/patch, mã sinh slang 4.19.2;
  `dependabot.yml` chỉ gom minor/patch, bỏ qua webrtc >=0.15 + tokio-cron-scheduler >=0.14. Cục bộ: cargo test/clippy,
  CLI, server, OSV, flutter analyze + test (135 + 21), kiểm bản dịch đạt; CI xanh cả iOS Simulator + macOS chạy thử.
  Build thử `release-lotus.yml` trên main (run 44464294694) xanh 12 job; AppImage x64 mở thật trên WSLg 60 giây: không
  `INIT_ERROR`, server HTTPS cổng 53420 chạy.
  Bài học: `dart format` sau `fix_slang_format.py` gộp lại dấu `;` => cổng mã sinh đỏ; đừng format `lib/gen`.
  **#89** (ủy quyền C): chuỗi xin quyền iOS tiếng Anh mặc định + `vi.lproj/InfoPlist.strings`, `apple.yml` kiểm; kết
  luận mã hóa xuất khẩu. Rà Release mọi repo `tsudev-org`: chỉ lotus-share có bảng VirusTotal; repo khác chưa có dữ
  liệu quét => chưa lập phiếu (cần workflow VirusTotal dùng chung, P1 phiếu P2). `tsudev-tsudev/app-la-ban` chưa có Release.

- 19/11/2026 (lotus-share-fc) - **SỰ CỐ 26.11.1801 + bản sửa `v26.11.1901`**: 26.11.1801 không mở được trên Windows,
  Linux, macOS, Android (màn hình lỗi "codegen version (2.12.0) should be the same as runtime version (2.13.0)"); CLI
  không ảnh hưởng. Nguyên nhân: `ceb85a9d` (nâng phụ thuộc) nâng gói Dart `flutter_rust_bridge` 2.13.0, mã sinh + crate
  Rust `=2.12.0`. Phát hiện nhờ ảnh chụp macOS của `apple.yml` (PR #80). Sửa #81: ghim Dart `2.12.0`, test
  `frb_version_test` (kiểm ngược: lock 2.13.0 => đỏ), Dependabot bỏ qua gói này. Phát hành `v26.11.1901` (22 tệp,
  SHA256SUMS khớp, `gh attestation verify` đạt); VirusTotal gắn cờ 4 tệp Windows 1-2/74 => chủ dự án chọn **Publish
  ngay** (01:11 UTC, ghi chú VirusTotal + thông báo bản sửa trong Release notes). PR #84 `phien-ban.json` 26111901 + deploy
  (đo: `/tai/*` 7 đường dẫn -> 26.11.1901). Scoop + Homebrew tự lên 26.11.1901 (hash khớp). Bài học: phép chạy thử phải
  bắt màn hình lỗi khởi động (`LOTUS_SHARE_INIT_ERROR: `, `app/lib/config/init_error.dart`).
- 19/11/2026 (lotus-share-fc) - **Apple** PR #80: `apple.yml` (iOS không ký + Simulator, macOS chạy thử, ảnh chụp),
  PrivacyInfo, bỏ `aps-environment`, `scripts/apple/*` + bước gated trong `release-lotus.yml`, tài liệu + hồ sơ App
  Store. iOS cần vá `nix` 0.26.4 (`libc` 0.2.191 bỏ `sockaddr_ctl` trên iOS) => bản chép `packages/vendor/nix-0.26.4` +
  `[patch.crates-io]`; CodeQL bỏ qua `packages/vendor/**` (chủ dự án đồng ý). Phiếu toàn hệ AP1 gửi phiên điều phối.
- 19/11/2026 (lotus-share-fc) - **TC2** PR #85: TsuFiles không còn là client giao thức; hợp đồng "mở kèm tệp"
  `docs/MO-KEM-TEP.md` + test khóa; bỏ tên TsuFiles khỏi `GIAO-THUC-LOTUS-V2.md`. tsufiles#119 đã dùng.

- 19/11/2026 (lotus-share-fc) - **T3 + T2 (phần Lotus Share)** PR #79: app người dùng mới theo ngôn ngữ + giao diện hệ
  thống (chưa có bản dịch => tiếng Anh), `_migrate6` giữ tiếng Việt + Tối cho máy đã cài chưa từng chọn; test bắt buộc
  PRODUCT_POLICY 1.4 (`system_defaults_test.dart`). Website `tsudev-theme` mặc định `system` (check-theme kiểm khách mới
  theo máy). Chữ hiển thị `TsuDEV` (website, bản dịch vi/en, CompanyName/LegalCopyright, AppPublisher Inno, CLI,
  README); định danh máy đọc giữ nguyên. Tím hoa sen giữ (chủ dự án chốt 19/11). Áp vào bản phát hành kế tiếp.
- 19/11/2026 (lotus-share-fc) - Kho APT/RPM: chủ dự án đã duyệt run 44113082063; đo `pkg.tsudev.com`: `lotus-share` +
  `tsudev-lotus` 26.11.1801-1 (amd64, arm64), RPM x86_64/aarch64 trong `catalog.json`, tệp trả 200. Còn 2 run
  `xuat-ban` chờ duyệt (44332608025, 44376379671) - không chặn Lotus Share.

- 18/11/2026 (lotus-share-9c) - **Phát hành `v26.11.1801`** (chủ dự án ủy quyền): Publish 15:53 UTC (ngoại lệ VirusTotal
  có ghi, phiếu 20261118-02); PR #72 (package.json + phien-ban.json `moiNhat` 26111801); website deploy - đo production:
  `/tai/*` 7 đường dẫn 302 tới tệp 26.11.1801, `phien-ban.json` mới, trang Tải về hiện 26.11.1801. Scoop
  scoop-bucket#23 (`lotus-share` + `tsudev-lotus`, hash đo trên tệp), Homebrew homebrew-tap#12 (2 cask + `cap-nhat.py`,
  CI nâng cấp thật tên cũ đạt). Mô tả kênh bỏ "tương thích/bản Việt hóa LocalSend". Phiếu V1 mục 6 đã ghi.

- 18/11/2026 (lotus-share-9c) - **Khuôn phiên bản V1** (PR #69): `26.11.1801+26111801`, nhãn `vYY.M.DDNN`, tệp
  `lotus-share_{ver}_{os}-{arch}` (AppImage giữ tên cũ - ngoại lệ AGENTS B.4), Runner.rc FileVersion `YY.M.DDNN.0` (số
  build cũ tràn 16 bit), job VirusTotal dùng chung. Build thử 44312597517 kiểm trên tệp: APK versionCode 26111801,
  FileVersion 26.11.1801.0, CLI `--version`, AppImage giữ thông tin zsync. Ruleset nhãn mở rộng `refs/tags/v*`. Nhãn
  `v26.11.1801` đã đẩy; run 44320817020 dựng đủ 22 tệp, VirusTotal gắn cờ 4 tệp Windows -> nháp (phiếu 20261118-02).

- 18/11/2026 - Chủ dự án xóa bản nháp Release `v2.0.0-lotus.6` (đo: `release not found`, nhãn còn trên origin).

- 18/11/2026 (lotus-share-a1) - **PR #66** (gộp, CI xanh 13 kiểm): nâng phụ thuộc Rust/Dart trong phạm vi tương thích
  thay Dependabot #8 (kéo `chrono-tz 0.10.4` dính RUSTSEC-2026-0555 + `webrtc` phá API) và #65 (`test ^1.32` không giải
  được) - đã đóng cả hai kèm ghi chú; **#60** clippy lõi `-D warnings` (sửa hết cảnh báo, ngoại lệ có lý do ở
  `packages/core/clippy.toml`) + CI chạy test CLI; **#58** CLI kiểm `phien-ban.json` lúc khởi động (`cli/src/update_check.rs`,
  bỏ kiểm `--khong-kiem-cap-nhat`), chạy thật với production: build 65 chạy tiếp, tạm hạ build 60 -> thoát 1. Bảng 6
  ngưỡng SignPath (0/6, Scorecard 6.8).

- 18/11/2026 (lotus-share-5e) - **Bảo mật + uy tín + giao diện** (nhận #49/#51 từ phiên điều phối projects-e4):
  #49 quy ước v3.7.0 + astro/marked về devDependencies (chủ dự án chọn phương án (a), phiếu 20261118-01 mục 3.3) +
  chấp nhận RUSTSEC-2026-0543; #51 ci.yml ghim SHA + `permissions: contents: read` (7 cảnh báo CodeQL Actions);
  #55 AppImage ARM64 urllib3 2.8.0 + lief 0.17.6 (9 cảnh báo Dependabot; build thử THẬT run 44165028549
  xanh cả 12 job, gồm Linux ARM64); #54 client `danger_accept_invalid_certs` chỉ còn sau tính năng `test-util` (CodeQL
  rust/disabled-certificate-check); #56 (Dependabot actions); phát hiện + sửa lỗ hổng thừa kế: công thức
  appimage-builder để `allow_unauthenticated: true` (thư viện đóng vào AppImage tải qua HTTP KHÔNG kiểm chữ ký, log
  `NO_PUBKEY 871920D1991BC93C`) - ghim khóa Ubuntu Archive 2018, bỏ
  `allow_unauthenticated` (#61; build thử run 44169959283 x64 + ARM64 xanh, `NO_PUBKEY` 0). Uy tín: #53 README
  tiếng Anh (README.vi.md) + OpenSSF Scorecard; #57 hồ sơ Best Practices `docs/best-practices.json`, CHANGELOG ghi
  RUSTSEC đã vá, CONTRIBUTING/SECURITY tiếng Anh; issue good first #58 #59 #60. Giao diện (phiếu 20261113-07): quét
  production 10 trang x 390/1280 x Tối/Sáng = OK; soi ảnh thấy chân trang di động một cột dài -> #52 lưới 2 cột.
  winget-pkgs#478033 nâng 2.0.0. Phiếu V1: khảo sát updater (mục 6 bản sao). **OpenSSF Best Practices passing 100%**
  (dự án 16860, nộp bằng `bp.cjs`, huy hiệu README). Website deploy (Version 30616e5e): quét production 7 trang OK.
  Scorecard 6.5 (đo 18/11 sau huy hiệu; trừ điểm không sửa được: Maintained - repo < 90 ngày, Code-Review - một người
  bảo trì, Fuzzing). Sửa được (#63): ghim digest ảnh Docker `server/Dockerfile` + Dependabot docker; bỏ 3 DLL MSVC x64
  khỏi repo (lấy từ Redist Visual Studio của máy chạy, kiểm chữ ký Authenticode Microsoft).

- 12-13/11/2026 (lotus-share-9e) - **Phát hành `v2.0.0-lotus.7` - Lotus Share độc lập** (chủ dự án đồng ý phát hành):
  PR #38 (máy Linux không hiện: bỏ quét mạng con khi đã có thiết bị trả lời; Windows dùng chung `settings.json` với
  LocalSend -> tên "Strategic Tomato"; tên tiếng Anh tự đổi sang tiếng Việt; nút sửa tường lửa Linux;
  `chan-doan-mang.sh`), PR #39 (giao thức riêng 53420 / `224.0.0.168` / `ff12::1075:5ea0` / `/api/lotus/v2`, di trú
  cấu hình v5, gỡ workflow/tài nguyên/liên kết LocalSend, vendor `device_apps` + `permission_handler_windows`, trang
  Giới thiệu + Giấy phép mới, bắt buộc cập nhật qua `phien-ban.json`, 2.0.0+65), PR #42 (hằng multicast Rust vẫn
  224.0.0.167 -> CLI nghe sai nhóm; test `protocol_constants.rs` đối chiếu Dart/Rust). Nhãn `v2.0.0-lotus.6` KHÔNG
  phát hành (bản nháp đã xóa vì lỗi CLI; nhãn bất biến nên còn lại). Kiểm trên tệp thật lotus.7: 22 tệp, SHA256SUMS
  khớp, `gh attestation verify` đạt + từ chối tệp sửa 1 byte, CLI nghe UDP/TCP 53420 và tham gia `224.0.0.168` (đo
  `/proc/net/igmp`), `/api/localsend/v2/info` 404. Website deploy: `/tai/{windows,windows-arm,android,linux,macos}` =
  302 tới tệp lotus.7, `phien-ban.json` 200 `max-age=300`. Scoop + Homebrew `2.0.0-lotus.7`; pkg.tsudev.com APT
  `lotus-share 2.0.0-7` amd64/arm64 (agent duyệt run 43267747308). Phiếu cả hệ bắt buộc cập nhật: `~/projects/logs/handover/20261112-04_yeu-cau-bat-buoc-cap-nhat-he-sinh-thai.md`
  (tsudev: không áp dụng; tsudev-files: làm ở 2.4.1).

- 12/11/2026 (lotus-share-d7) - **Phát hành `v1.18.2-lotus.5`** (chủ dự án đồng ý): sửa khám phá thiết bị + bộ cài tường
  lửa (PR #35). 22 tệp, bộ cài mang tên `-setup.exe`. Đã kiểm trên tệp thật: SHA256SUMS khớp, `gh attestation verify` đạt
  + từ chối tệp sửa 1 byte, APK có `CHANGE_WIFI_MULTICAST_STATE`, ZIP Windows có `chan-doan-mang.ps1`. Website deploy lại,
  `/tai/windows` -> `...-windows-x86-64-setup.exe` lotus.5. Scoop + Homebrew tự lên lotus.5 (đo tệp trong repo). Kho
  pkg.tsudev.com: chờ chủ dự án duyệt (mục đầu hàng đợi).

- 12/11/2026 (lotus-share-d7) - **Sửa "không thấy nhau" + chuẩn hóa bộ cài/tải về** (PR #35, đã gộp; website đã deploy,
  đo `/tai/windows` = 302). Build thử run 43191034629 xanh mọi nền tảng; bộ cài x64 cài/gỡ thật (chế độ người dùng)
  trên máy phát triển đạt, lối tắt tiếng Việt đúng: lõi Rust gửi thêm
  broadcast có hướng song song multicast + chống trả lời trùng; Android giữ MulticastLock; card mạng ảo/VPN xếp cuối
  khi quét; bộ cài Inno tạo/xóa quy tắc tường lửa theo chương trình (xóa cả quy tắc Chặn), tự gỡ `tsudev-lotus` cũ, xóa
  khóa tự khởi động khi gỡ; công cụ `chan-doan-mang.ps1` (menu Start + ZIP; đã chạy thật trên máy phát triển); bộ cài
  đổi tên `-setup.exe`; website khối Tải nhanh + `/tai/<nen-tang>` (302, `_redirects`) + mục "Không thấy thiết bị?".
  Phiếu đồng bộ cả hệ: `~/projects/logs/handover/20261112-03_yeu-cau-bo-cai-chuan-tuong-lua-chan-doan-mang.md`.

- 12/11/2026 - Chủ dự án bật bắt buộc 2FA ở org `tsudev-org` (đã đo) và nộp đơn SignPath Foundation. Kho
  `pkg.tsudev.com` đã xuất bản lotus.4 (đo: `lotus-share`/`tsudev-lotus` 1.18.2-4 cho amd64 + arm64, RPM aarch64).

- 12/11/2026 (lotus-share-fc) - **Phát hành `v1.18.2-lotus.4`** (22 tệp, thêm Windows ARM64 exe/zip, Linux ARM64
  AppImage/zsync/tar.gz, CLI Linux/Windows ARM64). AppImage ARM64 (PR #32): appimage-builder chạy thẳng trên máy ARM
  (ảnh Docker chỉ amd64), phụ thuộc ghim hash `requirements-arm64.txt`, nguồn apt `ports.ubuntu.com`, `arch: aarch64`.
  Đã kiểm trên tệp thật: SHA256SUMS khớp, `gh attestation verify` trỏ `release-lotus.yml@refs/tags/v1.18.2-lotus.4`,
  từ chối tệp sửa 1 byte; AppImage ARM64 = runtime + `lotus_share` + lõi Rust đều aarch64, có thông tin cập nhật zsync.
  Website deploy lại (Tải về hiện lotus.4 + gói ARM64). Scoop + Homebrew (cả tên cũ) tự lên lotus.4, CI xanh.
  linux-packages PR #7: job `cai-thu-arm64` cài THẬT gói arm64 trên máy ARM (ubuntu 24.04, debian 12, fedora) gồm đường
  đổi tên `tsudev-lotus` -> `lotus-share` - đạt. winget #478033 qua 10 bước kiểm tự động, chờ người duyệt Microsoft.

- 12/11/2026 (lotus-share-fc) - winget: PR microsoft/winget-pkgs#478033 `tsudev.LotusShare` 1.18.2 (SHA-256 bộ cài khớp
  tệp tải về), đóng #477225, xóa nhánh `tsudev.Lotus-1.18.2`. Hướng dẫn chủ dự án `docs/vi/HUONG-DAN-KY-MA.md` (SignPath
  đối chiếu điều khoản cùng ngày; Apple: tạo chứng thư bằng openssl không cần Mac, quyền multicast) + 2 script đẩy bí
  mật; trang chính sách ký mã thêm phần tiếng Anh theo nhãn vai trò SignPath yêu cầu.
- 12/11/2026 (lotus-share-fc) - **ARM64**: `release-lotus.yml` thêm Windows ARM64 (bộ cài Inno `/DArm64` + ZIP, MSVC
  Redist ARM64 từ Visual Studio của máy chạy), Linux ARM64 (tar.gz), CLI Linux/Windows ARM64; job ARM `continue-on-error`.
  Build thử run 43139703302 xanh toàn bộ; đã tải artifact kiểm: ELF aarch64, PE 0xAA64 (exe, lõi Rust, vcruntime).
  `packaging/package.json` khai `windows-arm64`, `linux-arm64` (kho pkg.tsudev.com tự dựng .deb/.rpm arm64 từ bản sau).
  Gói .deb/.rpm x64: do `tsudev-org/linux-packages` dựng (không cần workflow trong repo này).
- 12/11/2026 (lotus-share-fc) - Gộp upstream `2e7ef197` (icon khay Snap), nâng `.standards-upstream` (PR #29).
- 12/11/2026 (lotus-share-fc) - **Kho gói đổi tên `lotus-share`** (phiếu `~/projects/logs/handover/20261112-02`):
  linux-packages #6 (tên riêng `tenRieng`, gói `.deb` chuyển tiếp `tsudev-lotus`, RPM Provides+Obsoletes; CI cài tên cũ thật
  từ pkg.tsudev.com rồi `apt upgrade`/`dnf upgrade` ra `lotus-share` - đạt 5 bản phân phối; sửa luôn lỗi xuat-ban định kỳ
  từ khi đổi tên) - đã xuất bản, đo `pkg.tsudev.com`: `lotus-share 1.18.2-3` + `tsudev-lotus 1.18.2-3` Depends lotus-share;
  scoop-bucket #2; homebrew-tap #1 (`cask_renames.json` KHÔNG chuyển máy đã cài - CI chứng minh, thay bằng cask tên cũ
  `deprecate!`). lotus-share #27 (`.desktop` "Lotus Share", `linux.formerNames`). Trang Tải về: lệnh cài `lotus-share`,
  bỏ tiền tố cũ khi nhận tệp phát hành, hướng dẫn chuyển cho máy đã cài bằng lệnh.
- 12/11/2026 - **Phát hành công khai `v1.18.2-lotus.3`** - bản Lotus Share đầu tiên (15 tệp `lotus-share-*`, có DMG macOS).
  Lần chạy đầu job macOS bị GitHub hủy (máy chạy, chưa chạy bước nào) -> xóa bản nháp, chạy lại job lỗi -> xanh toàn bộ.
  Đã kiểm trên tệp thật: SHA256SUMS khớp (DMG nằm trong tệp ký), `gh attestation verify` đạt + từ chối tệp sửa 1 byte,
  CLI in `lotus-share-cli 1.18.2`, APK định danh `com.tsudev.lotusshare`. Website deploy lại: Tải về hiện 1.18.2-lotus.3,
  11 gói, không trùng. Cloudflare: 3 Worker cũ/nhầm đã được chủ dự án xóa. Thư mục máy đổi thành `~/projects/lotus-share`.
- 12/11/2026 - Deploy `lotus.tsudev.com` bằng Worker mới `lotus-share` (tài khoản tsudev, cấu hình wrangler riêng). Đã đo:
  tiêu đề "Lotus Share | tsudev", `/ung-ho/` 200, SHA-256 ảnh QR khớp ghim, Tải về 11 gói không trùng, CSP + HSTS giữ.
- 12/11/2026 (tsudev-lotus-0e) - **Đổi tên Lotus Share** (PR #21): tên hiển thị 57 ngôn ngữ, CLI, bộ cài, website,
  tài liệu; định danh mới `com.tsudev.lotusshare` / `lotus_share` / AppId `{21D09887-...}` / `lotus-share-cli`; repo đổi
  thành `tsudev-org/lotus-share` (tên cũ chuyển hướng; bảo mật + 3 ruleset giữ nguyên). Logo Lotus Share: bộ công cụ
  `prepare_brand.py` -> `gen_icons.py` -> `brand_assets.py` (icon mọi nền tảng, favicon, PWA, AVIF/WebP, OG). Bảng màu
  Lotus (app AA 4.81-9.06; quầng 3 màu trên web). Build thử đủ nền tảng xanh (run 43066623921).
- 12/11/2026 - Trang Ủng hộ `/ung-ho/` (PR #22, phiếu 20261112-01): VietQR một nguồn, ghim SHA-256, kiểm lúc build; app chỉ
  mở trang, ẩn trên iOS; FUNDING.yml + CODEOWNERS.
- 11/11/2026 (phiên tsudev-lotus-0e) - Bảo mật: thiết bị yêu thích chỉ tin dấu vân tay mTLS (chặn mạo danh để "Lưu
  nhanh" ở chế độ HTTP, PR #17); PIN nhận tệp/chia sẻ liên kết sinh 8 ký tự bằng CSPRNG fail-closed, tối thiểu 6 ký tự;
  vá `rustix` RUSTSEC-2026-0486. Rà soát: uuid v4 (CryptoRNG), session/token lõi Rust (getrandom) đều an toàn.
- 11/11/2026 - Chuẩn hóa hệ tsudev (PR #18): trang Ủng hộ chỉ dẫn tsudev.com / lotus.tsudev.com / GitHub
  (`forkSupportLinks`); gỡ `in_app_purchase` + StoreKit + `FUNDING.yml`; 56 tệp dịch đổi tên sản phẩm; máy chủ
  tín hiệu/STUN không còn localsend.org; issue template, CONTRIBUTING, CODE_SIGNING viết lại; trang
  `/chinh-sach-ky-ma/`. Build thử đủ nền tảng run 43051435568 (macOS/Android/Windows/CLI xanh; Linux kẹt apt Ubuntu).
- 11/11/2026 - CI website: cài Chromium không qua apt (kho Ubuntu lỗi DNS làm job quá giờ).
- 10/11/2026 - Phiếu `20261110-05` (giao diện đen + tím kiểu Supabase): website + app (mặc định Tối, màu nhấn tím).
  Chi tiết: mục Kết quả của phiếu. PR #11 đã merge; trang Tải về production không còn gói trùng (đã đo).
- 10/11/2026 - **Phát hành công khai `v1.18.2-lotus.2`** (bản mới nhất, 15 tệp): Windows exe/zip, Linux AppImage/zsync/
  tar.gz, 4 APK ký khóa tsudev, macOS DMG, CLI Linux/Windows, SBOM, SHA256SUMS + chữ ký Sigstore; chứng thực SLSA.
  Đã kiểm trên bản phát hành thật: SHA256SUMS khớp, `gh attestation verify` trỏ workflow tại nhãn, CLI chạy và in tiếng
  Việt. Trang `lotus.tsudev.com/tai-ve/` hiện đủ gói + SHA-256. `main` bảo vệ bằng 3 ruleset (PR + 11 kiểm tra bắt
  buộc; nhãn `v*-lotus.*` bất biến, chỉ quản trị tạo); repo bật tự merge (`gh pr merge --auto`).
- 10/11/2026 - Quy trình phát hành chạy xanh trọn vẹn (build thử run 42804114546, nhánh `fix/phat-hanh-lan-dau`):
  13 gói (Windows exe/zip, Linux AppImage/zsync/tar.gz, 4 APK ký khóa tsudev, macOS DMG, CLI Linux/Windows, SBOM),
  SHA256SUMS ký Sigstore, chứng thực SLSA v1 cho 15 tệp (Rekor). Đã tự kiểm: `gh attestation verify` đạt với tệp thật,
  từ chối tệp sửa 1 byte. Lần gắn nhãn `v1.18.2-lotus.1` trước đó hỏng (nhãn bất biến) -> phát hành thật là `-lotus.2`.
  Lỗi đã sửa: chú thích cuối dòng CMake, Gradle 8.14.3 + Kotlin 2.2.20 (mức tối thiểu Flutter 3.47.9), macOS ký ad-hoc +
  Xcode 26, AppImage thử lại khi máy chủ Ubuntu đồng bộ, bước kiểm chữ ký APK (định dạng apksigner, biến đè nhau).
- 10/11/2026 - Quy ước v3.3.0 (tsudev-standards#48 merge, nhãn v3.3.0) đồng bộ vào repo; cổng quy ước trong CI chặn thật (bỏ `continue-on-error`), em-dash kế thừa được miễn theo dòng.
- 10/11/2026 - Chủ dự án đẩy khóa ký APK lên GitHub Secrets (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, 05:20 UTC); dấu vân tay khớp giá trị ghim trong `release-lotus.yml`.
- 10/11/2026 (phiên 2) - Repo `tsudev-org/tsudev-lotus` (công khai): secret scanning + push protection, báo lỗi bảo
  mật riêng tư, Dependabot alerts/security updates đã bật TRƯỚC lần push đầu; homepage `https://lotus.tsudev.com`
  (site đang chạy, header bảo mật đúng).
- 10/11/2026 (phiên 2) - Định danh riêng mọi nền tảng (`com.tsudev.lotus`, `tsudev_lotus`, AppId Inno mới, CLI
  `tsudev-lotus-cli` + thư mục cấu hình riêng, AppImage tự cập nhật từ repo tsudev); icon mọi nền tảng sinh từ dấu
  hiệu cú tsudev (`tools/gen_icons.py`), logo trong ứng dụng không còn tô màu.
- 10/11/2026 (phiên 2) - Việt hóa: sửa 66 chuỗi vi.json dịch sai/máy móc (vd "Multicast address" thành "Đa phương
  tiện", "Exclude system apps" thành "Mở ứng dụng hệ thống"); đổi "LocalSend" thành tên sản phẩm ở 57 ngôn ngữ (giữ
  ở ghi công/ủng hộ tác giả gốc); trang web nhận tệp, lời xin quyền iOS/macOS, bộ cài Inno (tiếng Việt mặc định,
  `Vietnamese.isl` chính thức), menu macOS, gói Linux, toàn bộ CLI (kể cả `--help`). Kiểm: flutter analyze 0 lỗi,
  flutter test 92/92, cargo test CLI 41/41, web 9/9.
- 10/11/2026 (phiên 2) - Quy trình phát hành `release-lotus.yml` + `docs/vi/PHAT-HANH.md`: Windows (bộ cài + ZIP),
  Linux (AppImage + tar.gz), Android (APK ký khóa tsudev, ghim dấu vân tay), macOS (DMG ad-hoc), CLI; SBOM SPDX,
  SHA256SUMS ký Sigstore keyless, chứng thực SLSA, bản nháp phát hành. Khóa APK RSA 4096 tạo ngoài repo.
- 10/11/2026 (phiên 2) - Em-dash: cơ chế miễn trừ theo dòng cho fork (tsudev-standards PR #48, 7 ca kiểm thử);
  `.standards-upstream` ở repo này (71 dòng kế thừa được miễn, xác minh trực tuyến); bắt và sửa 1 em-dash do fork
  thêm (`website/scripts/check-dist.mjs`); phiếu `20261110-01` gửi tsudev-files (đo thử: 295 dòng miễn, 1 vi phạm thật).

- 10/11/2026 - Website `website/` (Astro tĩnh, không JS, CSP chặt): 7 trang + 404, ảnh OG, security.txt. Build:
  check-dist 0 lỗi; axe-core WCAG 2.2 AA 8 trang x 2 chế độ màu, 0 lỗi; npm audit 0 lỗ hổng.
- 10/11/2026 - Gia cố PIN trong lõi Rust (`packages/core/src/http/server/common/pin.rs`): so sánh thời gian hằng, đếm lần
  sai theo khối /64 IPv6 + bỏ ánh xạ IPv4; 4 test mới. `cargo test --features full` đạt toàn bộ.
- 10/11/2026 - Nâng 7 crate có lỗ hổng (rustls, rustls-webpki, webpki-roots, webpki-root-certs, tokio, h2, lru).
  `tools/osv_scan.py`: 773 gói, 0 lỗ hổng chưa xử lý (4 mục chấp nhận có hạn, xem `docs/vi/KIEN-TRUC-BAO-MAT.md` mục 5).
- 10/11/2026 - Tiếng Việt mặc định (`app/lib/config/fork_config.dart` + `persistence_provider.dart`, giữ lựa chọn
  "Theo hệ thống"); bổ sung 7 khóa thiếu + 9 chuỗi còn tiếng Anh + tên thiết bị ngẫu nhiên tiếng Việt; nhóm khóa `tsudev`
  thay chuỗi viết cứng ở Giới thiệu/Cài đặt/chọn APK. `flutter analyze` 0 lỗi, `flutter test` 92/92.
- 10/11/2026 - Khởi tạo fork từ `localsend/localsend@8476c091` (v1.18.2) sau khi rà quét an toàn: gitleaks toàn lịch sử
  (4 khóa thử nghiệm công khai, đã miễn trong `.gitleaksignore`), không mã độc/tải-chạy trong script build, 3 DLL MSVC
  của Microsoft, không có trình tự cập nhật hay telemetry.

## Quyết định quan trọng

- 12/11/2026 - **Chủ dự án: Lotus Share là sản phẩm độc lập**, loại bỏ cấu hình/cơ chế/thông tin LocalSend. THAY THẾ các
  quyết định cũ "giữ tương thích giao thức LocalSend v2" và "giữ tên nội bộ để gộp upstream": giao thức riêng (cổng
  53420, `224.0.0.168`, `/api/lotus/v2/`), không gộp upstream nữa, bỏ remote `upstream` + `.standards-upstream`. Giữ dòng
  bản quyền gốc trong LICENSE/NOTICE/thông tin tệp chạy (Apache-2.0 mục 4c bắt buộc); trong app chỉ hiện ở Giấy phép.
- 12/11/2026 - Chủ dự án: bản cũ phải hiện hộp thoại bắt buộc cập nhật; áp dụng cả hệ (phiếu 20261112-04). Phiên bản
  2.0.0+65; so sánh bằng số build.
- 13/11/2026 - Chủ dự án chọn ký mã Windows TRẢ PHÍ (hướng 2) và hỏi chi phí cho cả hệ; agent đề xuất Certum Open
  Source (~€49/năm cả hệ) + Apple $99/năm. Chưa chốt nhà cung cấp, chưa mua (phiếu 20261113-02).
- 12/11/2026 - SignPath Foundation từ chối đơn đầu (lý do: dự án chưa đủ mức độ được biết đến công khai; mời nộp
  lại). Bản Windows tiếp tục chưa ký Authenticode; `CODE_SIGNING.md` ghi trạng thái thật.
- 13/11/2026 - Agent: `v2.0.0-lotus.6` bỏ (CLI sai nhóm multicast, chưa từng công khai), phát hành `v2.0.0-lotus.7` giữ
  build 65. Nhãn chỉ dùng một lần; bản kế tiếp là build 66.

- 12/11/2026 - Chủ dự án nộp đơn SignPath Foundation (Windows). Ký mã Apple (macOS + iOS) dời sang tháng 12/2026, làm
  khi có MacBook - không đăng ký Apple Developer trước đó.

- 11-12/11/2026 - Chủ dự án: tên **Lotus Share**, slug `lotus-share`; dùng logo riêng (lệch BRAND_ASSETS, đề xuất ở
  tsudev-standards phiếu 20261112-01); ĐỔI cả định danh cài đặt (bản tsudev-lotus cũ không tự cập nhật - trang Tải về có
  hướng dẫn); bảng màu Lotus giữ 3 chế độ. Agent giữ: alias `tsudev-lotus` trong keystore APK (đổi là hỏng ký), tên gói
  nội bộ `localsend_app`/crate `localsend` (cầu nối Rust-Flutter + gộp bản vá upstream - chờ chủ dự án quyết riêng).
- 11/11/2026 - Chủ dự án giao agent chọn phương án đổi tên: GIỮ tên nội bộ (`localsend_app`, crate `localsend`,
  package Kotlin) để gộp được bản vá bảo mật upstream; mọi thứ người dùng/khách GitHub thấy là tsudev. Ghi công
  LocalSend / Tien Do Nam (LICENSE, NOTICE, Giới thiệu, trang Bản quyền) là nghĩa vụ Apache-2.0 - không gỡ.
- 11/11/2026 - Trang Ủng hộ: chỉ địa chỉ thuộc hệ tsudev (kiểm thử `fork_config_test.dart` chặn); chủ dự án sẽ bổ sung
  kênh ủng hộ mới vào `forkSupportLinks`.
- 10/11/2026 - Tên miền website: `lotus.tsudev.com` (tên miền con 1 cấp, cùng kiểu `files.`, `trafficmonitor.`, `compass.`).
- 10/11/2026 - Giữ tương thích giao thức LocalSend v2 (cổng 53317, multicast 224.0.0.167): giá trị cốt lõi của sản phẩm.
- 10/11/2026 - Giữ tên gói Dart/crate (`localsend_app`, `localsend`) và định danh nền tảng ở bước đầu để gộp upstream dễ;
  đổi định danh là task riêng (xem hàng đợi).
- 10/11/2026 - LocalSend không có trình cập nhật trong ứng dụng (phân phối qua kho ứng dụng), nên "đổi link kiểm tra cập
  nhật" được hiện thực bằng: liên kết Trang chủ/Mã nguồn/Phát hành trỏ về `tsudev-org/tsudev-lotus` (`fork_config.dart`).
  Thêm trình tự cập nhật có ký số là việc sau, khi có quy trình phát hành.
- 10/11/2026 - Định danh: chỉ đổi định danh CÀI ĐẶT/hiển thị; giữ tên nội bộ (package Kotlin, kênh nền tảng, gói
  Dart, crate) để gộp upstream ít xung đột. Chi tiết `docs/vi/PHAT-HANH.md` mục 1.
- 10/11/2026 - Icon: dùng dấu hiệu chung tsudev (BRAND_ASSETS mục 12.3), không dùng logo LocalSend.
- 10/11/2026 - Flutter dùng bản ghim 3.47.9 (commit `c197ca51`) cài ở `~/.local/share/flutter-sdk/3.47.9`, tắt analytics.

## Sự cố bảo mật

- (chưa có)
