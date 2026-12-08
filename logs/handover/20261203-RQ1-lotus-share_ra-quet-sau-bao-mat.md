# PHIẾU TRAO ĐỔI LIÊN DỰ ÁN - RQ1: rà quét sâu + dọn sạch cảnh báo bảo mật repo `tsumind-org/lotus-share`

- **Mã phiếu**: 20261203-RQ1-lotus-share (`HD` + yêu cầu chủ dự án; phiếu mẹ `20261203-RQ1` ở bộ quy ước)
- **Từ**: `tsumind-org/tsumind-standards` (phiên điều phối `tsudev-standards-87`) - **Đến**: `tsumind-org/lotus-share` (`~/projects/lotus-share`)
- **Thời điểm**: 10:44 03/12/2026
- **Trạng thái**: ĐÓNG (09/12/2026)
- **Ưu tiên / hạn**: cao - chủ dự án yêu cầu trực tiếp 03/12/2026; báo về trong 48 giờ (ADR-0011 mục 2.5)
- **AKB**: `tsudisk#LES-20261203-0154`

## 1. Bối cảnh

Chủ dự án (03/12/2026) yêu cầu agent MỌI repo trên máy rà quét sâu và dọn sạch cảnh báo an ninh/bảo mật của repo mình, vá/chặn mọi lỗ hổng
đang tồn tại; đồng thời ủy quyền agent mỗi repo **tự xử lý PR Dependabot và cảnh báo bảo mật** của repo mình. Hai quyết định toàn hệ cùng ngày
(bộ quy ước `v13.0.0`, ADR-0011): (1) ruleset nhánh mặc định MỌI repo đòi **1 người duyệt**, 0 bypass; (2) **bảo mật chi phí 0** - không mua
GitHub Secret Protection/Code Security, dùng công cụ miễn phí.

## 2. Việc cần làm (chỉ repo này) - quy trình `SECURITY_BASELINE.md` mục 4.5

Script: `.standards/scripts/gh-ra-quet.sh` sau khi sync `v13.0.0`; trước đó dùng
`~/projects/tsudev-standards/tsudev-standards/scripts/gh-ra-quet.sh` (bản `main` của bộ quy ước).

- [ ] 1. Kiểm kê chỉ đọc: `gh-ra-quet.sh --sau` (thêm `npm/cargo audit`, `dotnet list package --vulnerable`, `flutter pub outdated`,
      `gitleaks` binary ghim sha256 toàn lịch sử, `tsuguard scan --history --all` - chỉ đếm). Ghi số "trước" vào mục 7.
- [ ] 2. PR Dependabot: vá/minor đủ rào chắn ADR-0004 2.3 ⇒ gom vào MỘT PR của máy (`git cherry-pick -x`, KHÔNG cài/chạy gói), đóng PR bot
      kèm liên kết; MAJOR ⇒ PR nâng cấp riêng + sửa mã.
- [ ] 3. Lỗ hổng bắc cầu gói cha chưa nâng ⇒ `overrides`/`resolutions`/`[patch]` lên bản vá, ghi lý do trong PR, `audit` = 0.
- [ ] 4. Code scanning: sửa nguyên nhân thật (CodeQL; Scorecard Pinned-Dependencies, Token-Permissions). Cảnh báo quy trình không sửa
      được ở mức repo ⇒ ghi `docs/THREAT_MODEL.md` mục rủi ro chấp nhận RỒI mới dismiss "won't fix" kèm trích dẫn. Code-Review/
      Branch-Protection KHÔNG dismiss (ADR-0011 sẽ sửa).
- [ ] 5. Secret scanning / gitleaks / tsuguard có phát hiện ⇒ HARD STOP `SECURITY_BASELINE.md` 12.1 điểm 4(c): báo chủ dự án, phiếu `XK`,
      không tự xoá lịch sử, không in giá trị.
- [ ] 6. Cấu hình: secret scanning + push protection + Dependabot alerts/security updates + private vulnerability reporting BẬT (repo
      Public; Private theo lớp bù ADR-0006); CodeQL default setup HOẶC workflow riêng. **KHÔNG tự sửa ruleset**: báo điều kiện ADR-0011
      mục 2.4 (tài khoản `nguoi-duyet` có quyền `write`? PR nào đang mở sẽ bị chặn?) để phiên điều phối áp.
- [ ] 7. Điền mục 7 (số trước/sau từng loại, PR), rồi `SendMessage` một dòng cho phiên điều phối `tsudev-standards`.

## 3. Bằng chứng - số "trước" do phiên điều phối đo (chỉ đọc, từ xa, 10:44 03/12/2026)

| repo | workflow đỏ | code scanning mở | Dependabot mở | secret scanning mở | PR Dependabot (quá 7 ngày) | số người duyệt bắt buộc | bypass_actors | audit cục bộ | gitleaks | tsuguard | số vi phạm ngưỡng |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `tsumind-org/lotus-share` | 0 | 8 | 0 | - | 2(0) | 0 | ? | - | - | - | 1 |

"-" = không đọc được (tính năng tắt / không quyền / repo Private không GHAS); "?" = không đủ quyền đọc `bypass_actors`. Các cột cục bộ
(audit, gitleaks, tsuguard) để repo tự đo bằng `--sau`.

## 4. Bài học rút ra (từ tsudisk, phiếu mẹ mục 4)

- `gh pr create ... | tail -1` che thông báo "already exists" - luôn `gh pr list --head <nhánh> --state all` trước.
- PR không có lượt CI: kiểm `githubstatus.com` trước khi đóng/mở PR hay đẩy commit rỗng (`GIT_WORKFLOW.md` 4.6, `scripts/ci-cho.sh`).
- Repo chỉ cho squash: `gh pr merge --merge` bị từ chối ⇒ đọc cài đặt repo trước (ADR-0002 mục 2 đã sửa).
- Scorecard Pinned-Dependencies báo `downloadThenRun` cả với `curl ... | node -e` chỉ đọc JSON ⇒ giữ phản hồi trong biến rồi phân tích.
- `secret_scanning_non_provider_patterns`/`validity_checks` `disabled` là trạng thái chấp nhận (chi phí 0) - không phải cảnh báo.

## 6. Tiêu chí xong

- 0 cảnh báo code scanning/Dependabot/secret mở chưa có lý do trong `docs/THREAT_MODEL.md`; 0 PR Dependabot mở > 7 ngày; workflow nhánh
  mặc định xanh; `gh-ra-quet.sh --cong` thoát 0 (trừ dòng ruleset nếu điều phối chưa áp).

## 7. Kết quả (phiên nhận điền)

- **Trước / sau** (code scanning · Dependabot · secret · PR Dependabot · workflow đỏ · audit · gitleaks · tsuguard): trước (03/12) 8 · 0 · - · 2(0)
  · 0 · - · - · - ; sau (09/12, `gh-ra-quet.sh --sau`) 3 · 0 · 0 · 2(0) · 0 · npm 0 sau #146 (3 cao qua `wrangler` dev, vá ở #146), cargo audit 3 (đều
  đã chấp nhận có hạn, trùng `deny.toml`) · gitleaks 1 · tsuguard 4. Code scanning còn mở: `Code-Review`, `Branch-Protection` (không dismiss,
  ADR-0011) + `Fuzzing` (tự đóng khi #149 gộp và Scorecard quét lại).
- **PR**: #142 (THREAT_MODEL, vá `serde_json` 1.0.157, 3 cảnh báo Scorecard), #144 (cargo-deny), #146 (`wrangler` 4.171.1), #149 (fuzz).
- **Dismiss có lý do** (số cảnh báo + mục `THREAT_MODEL.md`): code scanning 2 (Scorecard `Maintained` #84, `Vulnerabilities` #82 - mục 3);
  Dependabot 2 (`rsa` Marvin GHSA-c38w-74pg-36hr #12, #13 - `tolerable_risk`, mục 3, hạn 31/03/2027).
- **gitleaks/tsuguard lịch sử** (đã đọc, KHÔNG phải HARD STOP 4(c)): khoá PEM thử nghiệm công khai của upstream trong test `cert.rs` (đã có ở
  `.gitleaksignore`, cùng nội dung ở commit khác); 3 dòng `DEV_EMAIL`/`APP_PASSWORD` trong script macOS cũ của upstream (đã gỡ khỏi repo) là
  giá trị giữ chỗ (`@example.com`, chuỗi chữ cái tuần tự) - không có giá trị thật nào bị lộ. Job gitleaks của CI xanh.
- **Điều kiện ADR-0011 2.4** (`nguoi-duyet` có `write`? PR mở bị ảnh hưởng?): ruleset `main` đã áp (1 người duyệt, `bypass_actors` 0); PR của máy
  gộp qua `duyet-pr.py` bình thường.
- **Ngày**: 09/12/2026
- **Ghi chú cho phiên gửi**: Dependabot MAJOR #123 `qrcode` 0.15, #125 `flex_color_picker` 4.0 mở 7 ngày - làm PR nâng cấp riêng (STATE).
