# Hướng dẫn phát triển - Lotus Share

> Theo mẫu bộ quy ước (`TESTING_QUALITY.md` mục 9, ADR-0009 mục 2.2.1). Kiến trúc kỹ thuật: [`../KIEN-TRUC-KY-THUAT.md`](../KIEN-TRUC-KY-THUAT.md);
> phát hành và khoá ký: [`PHAT-HANH.md`](PHAT-HANH.md).

## 1. Target phát hành

- Windows: **`x64`** (một target). Máy Windows 11 ARM chạy bản x64 qua lớp giả lập Prism.
- Ngoại lệ ARM64: **không có** (`docs/adr/0003-dung-macos-ios-arm64-chay-tay.md`). Bản ARM64 đã phát hành giữ nguyên; trang Tải về
  tự ẩn mục ARM64 khi bản mới không có tệp.
- Đánh đổi đã chấp nhận khi chọn x64: lõi Rust (mã hoá TLS, băm SHA-256) chạy qua giả lập trên máy ARM - chậm hơn bản gốc nhưng
  truyền tệp trong mạng nội bộ vẫn bị giới hạn bởi Wi-Fi/LAN trước.
- Linux x64 + ARM64 vẫn dựng mỗi lần gắn thẻ (ngoại lệ duy nhất của hệ: Lotus Share làm Linux song song). macOS/iOS dừng.

## 2. Vòng lặp nhanh (Debug, tiến trình x64)

Flutter ghim ở `.fvmrc` (3.47.9). Máy WSL: `export PATH=$HOME/.local/share/flutter-sdk/3.47.9/bin:$PATH`.

| Việc | Lệnh |
| --- | --- |
| Chạy app Windows | `cd app && flutter run -d windows` (trước phát hành chạy thử gói x64 do CI dựng) |
| Chạy app Linux (WSL/máy Linux) | `cd app && flutter run -d linux` |
| Chạy app Android | `cd app && flutter run -d <mã thiết bị>` |
| CLI | `cd cli && cargo run -- --help` |
| Sau khi sửa `app/assets/i18n/*.json` | `cd app && dart run slang && python3 -I ../tools/fix_slang_format.py` |

Test và cổng kiểm (CI chạy cùng các lệnh này):

```bash
cd app && flutter analyze --fatal-infos && flutter test
cd .. && python3 -I tools/check_i18n_vi.py
(cd packages/core && cargo clippy --features full --all-targets -- -D warnings && cargo test --features full)
cargo deny --all-features check
(cd website && npm run check:ts && npm run build)
./scripts/check-standards.sh
```

Máy dùng `/tmp` là ổ RAM nhỏ: đặt `TMPDIR=~/.cache/lotus-tmp` trước khi chạy `flutter`/`cargo`.

Fuzz (nightly): `cd packages/core/fuzz && cargo +nightly fuzz run <goi_multicast|dto_v2|ten_tep> -- -max_total_time=60`.

## 3. Chạy tay kiến trúc phụ

CI chỉ dựng Windows ARM64 khi chạy tay (`workflow_dispatch`, mặc định tắt). Chạy trên `main` chỉ là build thử, KHÔNG tạo Release:

```bash
gh workflow run release-lotus.yml -f arm64=true
```

Workflow của nền tảng đã dừng (macOS/iOS) đã xoá; khôi phục khi chủ dự án ấn định lịch: lệnh `git show <commit>:<đường dẫn>` ở
ADR-0003 mục 3.

## 4. Độ chính xác (sản phẩm có chuyển đổi/xuất định dạng)

Không áp dụng: Lotus Share truyền nguyên byte tệp, không chuyển đổi định dạng. Tính toàn vẹn kiểm bằng SHA-256 nội dung
(`docs/GIAO-THUC-LOTUS-V2.md` mục 4.3, 4.4) và test `packages/core/tests/hash.rs`, `v2_server.rs`.
