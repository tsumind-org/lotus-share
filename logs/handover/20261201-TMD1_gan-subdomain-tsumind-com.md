# PHIẾU BÀN GIAO 20261201-TMD1 - Gắn tên miền `*.tsumind.com` cho repo `lotus-share`

- **Từ:** phiên `tsuswico` (01/12/2026, theo yêu cầu trực tiếp của chủ dự án)
- **Tới:** phiên agent của repo `lotus-share`
- **Trạng thái:** ĐÓNG (02/12/2026 - mọi tiêu chí mục 4 đạt)
- **Phiếu chủ (điều phối):** `~/projects/tsudev-standards/tsudev-standards/logs/handover/20261201-TMD1_hoan-thien-ten-mien-tsumind-com-va-subdomain-toan-he.md` - phiên `tsudev-standards` theo dõi, gắn chuyển hướng 301 và Access.
- **Liên quan:** phiếu `20261130-TM7_doi-ten-tsudev-tsumind.md` của repo này (mục B9), `.standards/docs/TSUMIND_MIGRATION.md`
  mục 3.1 + 4 (Giai đoạn A8: P1-T39, P1-T40) + 5 (Phase 5, 9).

## 0. Vì sao

Chủ dự án yêu cầu (01/12/2026) mỗi dự án **hoàn thiện tên miền `<nhãn>.tsumind.com`** của mình (D-15: cùng nhãn subdomain,
`*.tsudev.com` chỉ còn 301). Zone `tsumind.com` đã active (NS Cloudflare, Email Routing, TLS Full strict, WAF) nhưng **chưa có bản
ghi web nào** - không ai gắn thì mục B9 của phiếu TM7 kẹt mãi ở điều kiện "host mới trả 200".

## 1. Tên miền của repo này (kiểm kê API + DoH 01/12/2026)

| Host cũ | Host mới | Loại tài nguyên | Cấu hình |
| --- | --- | --- | --- |
| `lotus.tsudev.com` | `lotus.tsumind.com` | Worker custom domain `lotus-share` | `website/wrangler.jsonc` |

Lưu ý riêng:

- Mã còn tham chiếu `swico.tsudev.com`, `trafficmonitor.tsudev.com` (liên kết chéo) - `trafficmonitor` không còn là host sống; host đúng là `tramon`.

## 2. Việc cần làm

> **Chế độ 6b (phiếu chủ):** phiên điều phối có thể đã gắn hộ domain bằng API. Kiểm trước: `curl -sI https://<host>.tsumind.com`.
> Nếu đã gắn: bỏ bước gắn, nhưng **BẮT BUỘC** thêm dòng custom domain mới vào wrangler/cấu hình Pages của repo TRƯỚC lần deploy kế
> (deploy từ cấu hình cũ có thể gỡ domain vừa gắn), rồi làm tiếp các bước còn lại.

- [ ] **Gắn song song** tên miền mới cạnh tên cũ (KHÔNG xoá tên cũ):
  - Worker: thêm `{ "pattern": "<host>.tsumind.com", "custom_domain": true }` vào `routes` cạnh dòng cũ trong wrangler (wrangler tự tạo
    DNS + chứng chỉ; zone `tsumind.com` cùng tài khoản Cloudflare - đã đo).
  - Pages: thêm custom domain `<host>.tsumind.com` vào dự án Pages (API `pages/projects/<tên>/domains` hoặc dashboard); ghi tên dự án
    Pages + cách gắn vào tài liệu triển khai của repo để lần sau không phải dò.
  - R2: *Bucket → Settings → Custom Domains*.
- [ ] **Deploy bằng token của dự án** (`~/.config/tsumind/<repo>-cloudflare.env`, `KEY=VALUE`, 600) qua script deploy có bước kiểm chỉ-đọc.
  KHÔNG `wrangler login`/`logout`, không dùng phiên OAuth chung. Chưa có token/thiếu quyền ⇒ ghi việc 👤 vào `logs/STATE.md` với đúng
  quyền cần (`Workers Scripts:Edit` + `Workers Routes:Edit` trên zone `tsumind.com`, hoặc `Cloudflare Pages:Edit`) rồi làm phần mã trước.
- [ ] **Kiểm (P1-T40):** `curl -sI https://<host>.tsumind.com` trả **cùng mã** với host cũ, chứng chỉ khớp tên, có header bảo mật
  (HSTS do zone quyết - không tự thêm `preload`); nội dung trang giống host cũ.
- [ ] **Ứng dụng nhận cả hai tên** (giữ tên cũ tới TM11, gắn `TMNC-EXCEPTION`): CSP, CORS, OAuth redirect, danh sách host tin cậy,
  origin WebSocket/WebAuthn nếu có.
- [ ] **Bật B9** (phiếu TM7 của repo): canonical, `og:url`, `sitemap.xml`, `robots.txt`, link trong app/README/manifest đổi sang host mới
  qua MỘT chỗ cấu hình. Tên cũ vẫn phục vụ được.
- [ ] **Danh sách miễn trừ 301**: liệt kê mọi tiền tố đường mà bản app ĐÃ CÀI còn gọi vào host cũ (updater, API, tải tệp, kho gói).
  Phiên điều phối dùng danh sách này khi bật 301 `tsudev.com` → `tsumind.com` (TM10). Không có thì ghi "không có".
- [ ] Điền mục 5, nhắn phiên `tsudev-standards` (ListAgents → SendMessage; không có phiên thì để phiếu, phiên điều phối đo định kỳ).

## 3. KHÔNG được làm

- Không gỡ custom domain/route `*.tsudev.com`, không tự đặt 301 trên `tsudev.com` (phiên điều phối làm ở TM10 qua `tsumind-infra`).
- Không sửa bản ghi DNS/rule zone `tsumind.com` bằng tay hay từ repo này (IaC ở `tsumind-infra`); cần rule zone ⇒ nhắn phiên điều phối.
- Không gắn host nằm sau Cloudflare Access trước khi phiên điều phối xác nhận hostname mới đã vào ứng dụng Access.
- Không in/ghi giá trị token; không tạo/xoay token nền tảng. Không đổi tên repo/org; tên `tsudev*` cũ vẫn bất khả xâm phạm.

## 4. Tiêu chí nghiệm thu

- [ ] Mọi host mục 1: `curl -sI https://<host>.tsumind.com` = mã như host cũ, chứng chỉ hợp lệ - dán bảng đo vào mục 5.
- [ ] Host cũ `*.tsudev.com` vẫn chạy như trước.
- [ ] Build/test/cổng kiểm của repo xanh; `check-naming.sh` không báo tên mới sai.
- [ ] Mục B9 phiếu TM7 đánh dấu xong (hoặc ghi lý do chờ); danh sách miễn trừ 301 đã gửi.

## 5. Kết quả xử lý (agent repo `lotus-share` điền)

- 02/12/2026, agent-lotus, PR TMD1 (nhánh `feat/tmd1-lotus-tsumind-com`):
  - Gắn song song: `website/wrangler.jsonc` `routes` khai ĐỦ `lotus.tsumind.com` + `lotus.tsudev.com` (`TMNC-EXCEPTION`),
    ghim `account_id`; `website/scripts/check-dist.mjs` + `scripts/deploy-website.sh` chặn routes lệch `ten-mien.json`.
  - B9: nguồn tên miền DUY NHẤT `ten-mien.json` (website đọc lúc build; app `fork_config.dart` + CLI `update_check.rs` có
    test đối chiếu). Canonical, `og:url`, sitemap, robots, `security.txt`, og-image, README/manifest/pubspec/Inno/RPM ->
    `lotus.tsumind.com`; trang hệ sinh thái -> `tsumind.com`. App/CLI đọc `phien-ban.json` host mới, lỗi thì host cũ.
  - Ứng dụng nhận cả hai tên: site tĩnh, CSP `'self'`, không CORS/OAuth/WebSocket/WebAuthn - không có gì phải khai thêm.
  - **Deploy 02/12/2026** bằng token dự án `~/.config/tsumind/lotus-share-cloudflare.env` (`scripts/deploy-website.sh`, version
    `6ee90063`). Đo (`check-hosts.sh lotus` + curl):

    | Đường | `lotus.tsumind.com` | `lotus.tsudev.com` |
    | --- | --- | --- |
    | `/` | 200 (canonical host mới) | 200 |
    | `/phien-ban.json` | 200 | 200 |
    | `/tai-ve/` | 200 | 200 |
    | `/tai/windows` | 302 | 302 |
    | `/.well-known/security.txt` | 200 | 200 |

    `check-hosts.sh lotus`: ĐẠT - mã 200 (cũ 200), chứng chỉ đạt, header thiếu: không.
  - **Danh sách miễn trừ 301 (host `lotus.tsudev.com`)**: `/phien-ban.json` (app + CLI mọi bản đã cài, không theo chuyển
    hướng - 301 = mất bắt buộc cập nhật), `/tai-ve/` (nút "Tải bản mới" của bản đã cài), `/tai/*` (đường tải ngắn in
    trong tài liệu/QR cũ, 302 tới GitHub Releases), `/.well-known/security.txt` (RFC 9116). Mọi đường khác 301 được.
  - Còn giữ `pkg.tsudev.com` (kho APT/RPM, chờ `pkg.tsumind.com` của repo linux-packages) trong allowlist nhóm 3.
  - Check bắt buộc đổi tên: PR riêng (0.6.3), cặp tên cũ/mới gửi kèm tin nhắn cho phiên điều phối.

## Ghi chú phiên điều phối (01/12/2026, TMD1)

- Host `*.tsumind.com` của repo này là Worker ⇒ phiên điều phối KHÔNG gắn hộ qua API (lần deploy kế sẽ gỡ). Repo tự thêm vào `routes` rồi deploy; báo phiên điều phối host + mã curl + danh sách đường miễn 301.
- **Đã thử thực tế (Worker tạm, wrangler 4.160):** config CÓ `routes` ⇒ `wrangler deploy` ĐỒNG BỘ ĐÈ custom domain: host nào không khai trong `routes` bị GỠ. Khai ĐỦ host cũ + host mới trong cùng một lần deploy; đừng gắn qua API/dashboard rồi deploy từ config thiếu (AKB `tsumind-infra#LES-20261201-0910-9f92`).
Kiểm: `~/projects/tsumind-infra/scripts/check-hosts.sh <nhãn>` (mã giống host cũ, chứng chỉ, 4 header).
