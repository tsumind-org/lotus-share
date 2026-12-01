#!/usr/bin/env bash
# nhap-token-cloudflare.sh - CHỦ DỰ ÁN chạy để tạo ~/.config/tsumind/cloudflare-tsumind-workers.env: token TẦNG 1 nhóm
# `workers` của tài khoản TsuMIND (SECURITY_BASELINE 12.6, ADR-0003) - dùng chung cho mọi repo deploy Cloudflare Workers,
# đọc bởi scripts/deploy-website.sh. Thay tệp cũ lotus-share-cloudflare.env (thu hồi sau khi deploy kiểm chứng xong).
# Token CI (tầng 0, environment `production`) là token KHÁC, nhập ở Settings > Environments của repo.
#
#   Mở cửa sổ WSL riêng (cần nhập ẩn - lệnh "!" trong Claude Code không có stdin) rồi chạy:
#   ~/projects/lotus-share/scripts/nhap-token-cloudflare.sh
#
# - Token nhập ẩn (read -s): không hiện, không vào lịch sử shell, không nằm trên dòng lệnh, không bao giờ được in ra.
# - Kiểm với API Cloudflare TRƯỚC khi ghi (token active, đúng account_id ghim ở website/wrangler.jsonc, thấy 2 zone).
# - Ghi KEY=VALUE, thư mục 700, tệp 600, ổ Linux (SECURITY_BASELINE.md mục 12.2).
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
d="$HOME/.config/tsumind"; f="$d/cloudflare-tsumind-workers.env"
API="https://api.cloudflare.com/client/v4"
GHIM=$(sed -n 's/^[[:space:]]*"account_id":[[:space:]]*"\([0-9a-f]*\)".*/\1/p' website/wrangler.jsonc | head -1)
mkdir -p "$d"; chmod 700 "$d"
if [[ ! -t 0 ]]; then
  echo "Cần terminal nhập được. Mở cửa sổ WSL riêng và chạy: $0" >&2
  exit 2
fi

cat <<'EOF'
Tạo token (Account API token - sở hữu bởi tài khoản, ADR-0003): Cloudflare › Manage Account › Account API Tokens ›
Create Token › Custom token (trang sẽ tự mở).
  Tên: tsumind-workers-deploy-<YYYYMMDD>     Hạn (TTL): 30 ngày (ghi production, 12.6)
  Permissions:
    Account › Workers Scripts › Edit
    Zone    › Workers Routes  › Edit
    Zone    › Zone            › Read
  Zone Resources:    Include › Specific zone › tsumind.com   VÀ   Include › Specific zone › tsudev.com
  (KHÔNG cấp DNS Edit: custom domain đã có; thêm host mới là việc phiên điều phối. Zone cũ cần tới TM11 vì
   wrangler deploy đồng bộ custom domain lotus.tsudev.com)  # TMNC-EXCEPTION
  Client IP Address Filtering: IP máy này nếu cố định.   Continue › Create Token › Copy.
EOF
url="https://dash.cloudflare.com/$GHIM/api-tokens"
if command -v cmd.exe >/dev/null 2>&1; then cmd.exe /c start "" "$url" >/dev/null 2>&1 || true; else echo "Mở: $url"; fi

read -rsp "Dán API token (không hiện): " tok; echo
[[ "$tok" =~ ^[A-Za-z0-9_-]{30,}$ ]] || { echo "Token không đúng dạng - không ghi gì. Chạy lại."; exit 1; }
call() { curl -sS --max-time 20 -K - "$API$1" <<<"header = \"Authorization: Bearer ${tok}\""; }
{ call "/accounts/$GHIM/tokens/verify"; } | python3 -c 'import json,sys; d=json.load(sys.stdin); sys.exit(0 if d.get("success") and d["result"]["status"]=="active" else 1)' \
  || { echo "Cloudflare từ chối token (sai, hết hạn hoặc chưa active) - không ghi gì."; exit 1; }
echo "Token hợp lệ (active)."
for z in tsumind.com tsudev.com; do # TMNC-EXCEPTION: zone host cũ (tới TM11)
  acc=$(call "/zones?name=$z" | python3 -c 'import json,sys; r=json.load(sys.stdin).get("result") or []; print(r[0]["account"]["id"] if len(r)==1 else "")')
  [[ -n "$acc" ]] || { echo "Token không thấy zone $z - kiểm Zone Resources. Không ghi gì."; exit 1; }
  [[ "$acc" == "$GHIM" ]] || { echo "Zone $z thuộc tài khoản khác account_id ghim ở website/wrangler.jsonc - không ghi gì."; exit 1; }
  echo "  thấy zone $z (đúng tài khoản)"
done

tmp=$(mktemp "$d/.cloudflare-tsumind-workers.env.XXXXXX")
printf 'CLOUDFLARE_API_TOKEN=%s\nCLOUDFLARE_ACCOUNT_ID=%s\n' "$tok" "$GHIM" > "$tmp"
chmod 600 "$tmp"; mv -f "$tmp" "$f"
unset tok
echo "Đã ghi $f (600). Kiểm: scripts/deploy-website.sh --kiem"
echo "Ghi sổ hạn (12.6 ý 4): python3 ~/.claude/hooks/so-han.py them ... (tên tệp, biến CLOUDFLARE_API_TOKEN, hạn, tên trên dashboard)"
