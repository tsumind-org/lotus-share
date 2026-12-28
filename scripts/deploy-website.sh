#!/usr/bin/env bash
# deploy-website.sh - đưa website/ (Worker Static Assets `lotus-share`) lên Cloudflare bằng token CỦA DỰ ÁN, không dựa
# vào phiên `wrangler login` chung của máy (có thể đang ở tài khoản khác).
#
#   scripts/deploy-website.sh --kiem   chỉ đọc: đúng tài khoản, token đọc được Worker + custom domain; không ghi gì
#   scripts/deploy-website.sh          kiểm như trên, build (npm run build) rồi `wrangler deploy`, rồi đo mọi host
#
# Thông tin xác thực theo tầng (SECURITY_BASELINE mục 12.6, ADR-0003 bộ quy ước, phiếu logs/handover/20261202-TK1-ADR3):
#   - Tầng 0 (đích chuẩn): CI - workflow website-deploy.yml, environment `production` (chỉ nhánh main), secret
#     CLOUDFLARE_API_TOKEN của repo này (token KHÁC token máy agent); script nhận token qua biến môi trường.
#   - Tầng 1 (máy agent, xem trước/khẩn cấp): ~/.config/tsumind/cloudflare-tsumind-workers.env (KEY=VALUE, 600):
#     CLOUDFLARE_API_TOKEN + CLOUDFLARE_ACCOUNT_ID. Quyền: Account > Workers Scripts: Edit; Zone tsumind.com + tsudev.com >  # TMNC-EXCEPTION: zone cũ tới TM11
#     Workers Routes: Edit + Zone: Read (custom domain tự tạo DNS + chứng chỉ). Token `cloudflare-tsumind-pages.env` KHÔNG đủ
#     (chỉ Pages, không thấy zone - đo 02/12/2026).
#   - Tầng 2: KHÔNG có lý do - Workers chỉ cấp quyền theo cả account; zone tsumind.com/tsudev.com dùng chung cả hệ.  # TMNC-EXCEPTION
#     Tệp cũ ~/.config/tsumind/lotus-share-cloudflare.env chỉ còn là CHUYỂN TIẾP khi chưa có tầng 1; có tầng 1 + deploy
#     kiểm chứng xong thì chủ dự án thu hồi tệp đó (gộp token: chuyển chỗ dùng TRƯỚC, thu hồi SAU).
#   - KHÔNG dùng ~/.config/tsumind/cloudflare.env (token hạ tầng của tsumind-infra). KHÔNG `wrangler login`.
# Agent không tự tạo/xoay token.
# Script KHÔNG in giá trị token.
#
# CHÚ Ý: `wrangler deploy` đồng bộ ĐÈ custom domain theo `routes` trong website/wrangler.jsonc - host không khai bị GỠ.
set -euo pipefail
# Theo vị trí script, không theo thư mục đang đứng: chạy từ repo khác thì git trả gốc của repo đó (KN-0090).
cd "$(dirname "${BASH_SOURCE[0]}")/.."

CHI_KIEM=0
for a in "$@"; do
  case "$a" in
    --kiem) CHI_KIEM=1 ;;
    *) echo "Tham số lạ: $a" >&2; exit 2 ;;
  esac
done

CFG=website/wrangler.jsonc
GHIM=$(sed -n 's/^[[:space:]]*"account_id":[[:space:]]*"\([0-9a-f]*\)".*/\1/p' "$CFG" | head -1)
[[ -n "$GHIM" ]] || { echo "Không đọc được account_id ghim trong $CFG." >&2; exit 1; }
TANG1="$HOME/.config/tsumind/cloudflare-tsumind-workers.env"
CHUYEN_TIEP="$HOME/.config/tsumind/lotus-share-cloudflare.env"   # tầng 2 cũ, thu hồi khi tầng 1 chạy được

if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
  [[ -n "${CLOUDFLARE_API_TOKEN:-}" ]] || { echo "CI: thiếu secret CLOUDFLARE_API_TOKEN (environment production)." >&2; exit 1; }
  echo "Token: tầng 0 - secret của environment production (CI)."
else
  TEP=""
  for t in "$TANG1" "$CHUYEN_TIEP"; do [[ -f "$t" ]] && { TEP="$t"; break; }; done
  [[ -n "$TEP" ]] || { echo "Thiếu token tầng 1 $TANG1 (chủ dự án tạo theo ADR-0003, quyền ở đầu script)." >&2; exit 1; }
  quyen=$(stat -c %a "$TEP")
  [[ "$quyen" == 600 ]] || { echo "Tệp token $TEP có quyền $quyen, cần 600." >&2; exit 1; }
  unset CLOUDFLARE_API_TOKEN CLOUDFLARE_ACCOUNT_ID
  set -a; # shellcheck disable=SC1090
  . "$TEP"; set +a
  [[ -n "${CLOUDFLARE_API_TOKEN:-}" ]] || { echo "$TEP thiếu CLOUDFLARE_API_TOKEN." >&2; exit 1; }
  if [[ "$TEP" == "$CHUYEN_TIEP" ]]; then
    echo "Token: CHUYỂN TIẾP $TEP - chưa có tầng 1 $TANG1 (ADR-0003); nhắc chủ dự án tạo rồi thu hồi tệp này." >&2
  else
    echo "Token: tầng 1 ($TEP)."
  fi
fi
# Tệp/secret có khai tài khoản thì phải trùng giá trị ghim (12.6 ý 2).
if [[ -n "${CLOUDFLARE_ACCOUNT_ID:-}" && "$CLOUDFLARE_ACCOUNT_ID" != "$GHIM" ]]; then
  echo "Token thuộc tài khoản khác account_id ghim trong $CFG - dừng." >&2; exit 1
fi
export CLOUDFLARE_ACCOUNT_ID="$GHIM"

# Host khai trong routes (custom_domain) - deploy sẽ đồng bộ đúng tập này.
mapfile -t HOSTS < <(sed -n 's/.*"pattern":[[:space:]]*"\([^"]*\)".*"custom_domain":[[:space:]]*true.*/\1/p' "$CFG")
[[ ${#HOSTS[@]} -gt 0 ]] || { echo "Không đọc được host nào trong routes của $CFG." >&2; exit 1; }
echo "Host khai trong routes: ${HOSTS[*]}"
# routes phải khớp ten-mien.json (host mới + host cũ) - thiếu host cũ là deploy GỠ nó, app đã cài mất phien-ban.json.
can=$(python3 -I -c 'import json,sys,urllib.parse as u; d=json.load(open(sys.argv[1])); print("\n".join(sorted(u.urlsplit(d[k]).hostname for k in ("trangSanPham","trangSanPhamCu"))))' ten-mien.json)
[[ "$(printf '%s\n' "${HOSTS[@]}" | sort)" == "$can" ]] || { echo "routes trong $CFG khác ten-mien.json (cần: $(echo $can)) - dừng." >&2; exit 1; }

# Kiểm chỉ-đọc: token đọc được custom domain của tài khoản; báo host nào sẽ được THÊM / bị GỠ khi deploy.
API="https://api.cloudflare.com/client/v4/accounts/$CLOUDFLARE_ACCOUNT_ID"
# Phản hồi giữ trong biến rồi mới phân tích (không ống curl | python - Scorecard Pinned-Dependencies "downloadThenRun").
hien=$(dl=$(curl -fsS -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" "$API/workers/domains?service=lotus-share") \
  && python3 -I -c 'import json,sys; d=json.loads(sys.argv[1]); assert d["success"]; print("\n".join(x["hostname"] for x in d["result"]))' "$dl") \
  || { echo "Không đọc được custom domain của Worker (thiếu quyền Workers Scripts?)." >&2; exit 1; }
for h in "${HOSTS[@]}"; do grep -qxF "$h" <<<"$hien" && echo "  giữ  $h" || echo "  THÊM $h"; done
while IFS= read -r h; do
  [[ -z "$h" ]] && continue
  printf '%s\n' "${HOSTS[@]}" | grep -qxF "$h" || echo "  GỠ   $h  (không khai trong routes)" >&2
done <<<"$hien"
# Zone của mọi host phải nằm trong tài khoản (custom domain tự tạo DNS + chứng chỉ).
for h in "${HOSTS[@]}"; do
  zone=${h#*.}
  n=$(dz=$(curl -fsS -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" "https://api.cloudflare.com/client/v4/zones?name=$zone&account.id=$CLOUDFLARE_ACCOUNT_ID") \
    && python3 -I -c 'import json,sys; print(len(json.loads(sys.argv[1])["result"]))' "$dz") || n=0
  [[ "$n" == 1 ]] || { echo "Token không thấy zone $zone trong tài khoản - dừng." >&2; exit 1; }
done
echo "KIỂM ĐẠT."
[[ "$CHI_KIEM" == 1 ]] && exit 0

cd website
npm run deploy
cd ..

# Đo sau deploy (chứng chỉ mới có thể cần vài phút). Host chính (routes đầu tiên) phải trả 200; host cũ được phép
# 301/308 về đúng host chính (quy tắc chuyển hướng ở zone cũ, TSUMIND_MIGRATION A9: tên miền cũ chỉ còn 301).
CHINH=${HOSTS[0]}
LOI=0
for h in "${HOSTS[@]}"; do
  ma=000; dich=""
  for _ in $(seq 1 20); do
    read -r ma dich < <(curl -s -o /dev/null -w '%{http_code} %{redirect_url}\n' "https://$h/") || ma=000
    [[ "$ma" == 200 ]] && break
    [[ "$h" != "$CHINH" && ( "$ma" == 301 || "$ma" == 308 ) && "$dich" == "https://$CHINH/" ]] && break
    sleep 15
  done
  echo "  $h -> $ma${dich:+ -> $dich}"
  [[ "$ma" == 200 || ( "$h" != "$CHINH" && "$dich" == "https://$CHINH/" ) ]] || LOI=1
done
exit "$LOI"
