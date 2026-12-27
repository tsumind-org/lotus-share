# PHIẾU BÀN GIAO - phát hành 26.12.2701 và app iPhone

- **Mã phiếu**: BG-0044
- **Từ / Đến**: phiên lotus-share 27/12/2026 → phiên lotus-share kế tiếp (máy `dell`)
- **Trạng thái**: MỞ

Đọc phiếu này, rồi mục ĐANG PHÁT HÀNH ở `logs/STATE.md`. Phase IOS1, IOS2, WEB1 đang nằm ở PR #258, **chưa có trong `docs/PLAN.md` của `main`**.

## 1. Chủ dự án đã quyết ngày 27/12/2026

- Lotus Share làm app iPhone song song, chạy tốt từ iPhone 8 trở lên. macOS vẫn dừng.
- Hoàn thiện app bằng `.ipa` tự ký trước, sau đó đăng ký Apple Developer. Không đăng `.ipa` lên website hay GitHub Release.
- Trang Tải về của mọi sản phẩm phải ưu tiên bản đúng thiết bị đang mở (HD-0290). Lotus Share làm mẫu ở Phase WEB1.

## 2. Bản 26.12.2701

- Thẻ `v26.12.2701` tại `6fcb5824`, run 51979284519. `ky-android` và `release` đã được duyệt. Bản nháp có 32 tệp.
- Đã kiểm bản nháp, ĐẠT: 30/30 mã băm và chứng thực SLSA, 7/7 mô tả gói, 4 APK đúng khoá cũ `ad1be603…`, `versionCode` 261227010-013. Bản tải về ở
  `~/.cache/lotus-tmp/kiem/2701`.
- VirusTotal: xem mục 5.
- Chưa thử trên máy thật. 👤 thử Windows và Android theo STATE, đạt mới Publish. Các bước sau Publish cũng ở STATE.

## 3. App iPhone (PR nháp #258, worktree `~/worktrees/tsumind-org/lotus-share/feat-ios-song-song`)

Đã biết:
- `.ipa` chưa ký dựng được trên CI (27,7 MB). Mọi tệp chạy trong gói là arm64, nhận từ iOS 15.
- App mở được trên iPhone giả lập đời mới nhất: giao diện tiếng Việt, máy chủ mở cổng 53420 (run 51984650750, đỏ vì phép kiểm cũ sai).
- Chủ dự án mở `.ipa` ngay trên iPhone 8 và không cài được, vì tệp chưa ký. Muốn thử phải ký bằng Sideloadly trên Windows (`docs/vi/APPLE-IOS-MACOS.md` mục 2).

Chưa biết: app có chạy trên iPhone 8 hay không (mục 5), và có tự tìm thấy máy khác trên iPhone thật khi thiếu quyền multicast hay không. Đọc mã thì lỗi multicast chỉ bị
ghi log, app còn quét HTTP sau 1 giây.

Bẫy đã gặp:
- Cổng quy ước của #258 đỏ vì máy GitHub dùng giờ UTC, chưa tới ngày 27/12 trong lịch nền tảng. Chạy lại sau 07:00 ngày 27/12 là đạt. Không lùi ngày.
- Job macOS bị huỷ với lời "not acquired by Runner": GitHub thiếu máy, chạy lại job.
- "Unable to connect to simulator" khi tải iOS 16: đã thêm `-runFirstLaunch` và thử lại ở `600cba8f`.
- Máy chủ của app đòi chứng thư phía gọi, nên `curl` thường không gọi được. Muốn thử gửi/nhận thì dùng `lotus-share-cli`.
- Commit cuối của #258 mang `[skip ci]` nên chưa có check. Commit kế tiếp sẽ chạy lại đủ; bỏ `[skip ci]` khỏi tiêu đề khi gộp.

## 4. Thứ tự việc

1. Đọc kết quả ở mục 5. iOS đỏ thì sửa trước.
2. Bản 26.12.2701: chờ 👤 thử và Publish, rồi làm các bước sau Publish ở STATE.
3. #258: đẩy commit mới, đủ check xanh, rà độc lập (có workflow nên thuộc làn C), chuyển khỏi nháp rồi gộp qua `duyet-pr.py`.
4. Phase IOS1 theo PLAN: gửi/nhận hai chiều với CLI trong CI, thiếu quyền multicast, phần mở rộng Chia sẻ khi tự ký, chạy nền, màn 4,7 inch.
5. Phase WEB1: làm được ngay, không phải chờ IOS1 hay HD-0290.
6. #254 kèm Android B: chỉ sau khi 26.12.2701 đã Publish và 👤 đã nạp khoá mới.

Phiếu đã gửi bộ quy ước, chờ trả lời: HD-0289 (lịch iOS, cách bắt buộc cập nhật trên iOS) và HD-0290 (trang Tải về). Hai tệp nằm ở `logs/handover/` của
`tsumind-standards`, chưa commit theo đúng quy ước phiếu; lúc gửi không có phiên điều phối nào mở trên máy này.

## 5. Kết quả hai cổng cuối

- iOS (run 51992155227, commit `600cba8f`): `.ipa` dựng ĐẠT. Lượt thử iPhone 8 bị huỷ trước khi bắt đầu vì GitHub thiếu máy macOS, nên bản sửa bước tải iOS 16
  CHƯA được kiểm. Đã bấm chạy lại lúc bàn giao: đọc kết quả ở cùng mã run, artifact `ios-gia-lap`. Bị huỷ nữa thì cân nhắc đổi job này sang máy `macos-26`.
- VirusTotal (run 51979284519): job đỏ vì đúng một tệp, bộ cài Windows x64, bị 1 engine gắn cờ (26.12.2502 là 3/74). Các tệp khác không bị báo lỗi. Bản vẫn
  ở dạng nháp. Báo cáo: https://www.virustotal.com/gui/file/273f4c20729bc6f99d611213f5599e547af5d6abf32dec43bb54396c743411ed
  Việc còn: đọc tên engine, ghi `docs/store/antivirus.md`, nộp báo nhầm cho hãng đó; 👤 chủ dự án quyết Publish.

## 6. Cập nhật 07:30 ngày 27/12/2026

- Mục 3 và mục 4 điểm 1, 3, 5 ĐÃ XONG: #258 gộp ở `895f61ee`, WEB1 gộp ở #259. Việc IOS1 còn lại xem `docs/PLAN.md`.
- `.ipa` để 👤 tự ký thử: artifact `ios-ipa-chua-ky` của run 52023325514 (giữ 14 ngày). Cần thử phần Chia sẻ và khoá màn hình lúc đang truyền, vì CI không thử được.
- Job giả lập chạy trên `macos-26`: `macos-15` ba lần liền không được cấp máy.
- `flutter test` trên máy `dell`: `export PATH=$HOME/.cache/lotus-gtk-sysroot/bin:$HOME/.local/share/flutter-sdk/bin:$PATH`, thêm `--no-pub`.
- Còn chờ 👤: thử bản nháp 26.12.2701 rồi Publish (mục 2). Phiếu HD-0289 chưa được trả lời; HD-0290 cũng vậy.
