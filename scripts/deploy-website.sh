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
#   - Tầng 1 (máy agent, xem trước/khẩn cấp): bó `cloudflare-tsumind-workers` trong kho, script tự gọi lại chính nó qua
#     `tsu-kv chay` (mục 12.7, ADR-0058); KHÔNG đọc tệp token, kho không truy cập được thì dừng. Quyền: Account > Workers
#     Scripts: Edit; Zone tsumind.com + tsudev.com > Workers Routes: Edit + Zone: Read.  # TMNC-EXCEPTION: zone cũ tới TM11
#   - Tầng 2: KHÔNG có lý do - Workers chỉ cấp quyền theo cả account; hai zone trên dùng chung cả hệ.
#   - KHÔNG dùng token hạ tầng của tsumind-infra. KHÔNG `wrangler login`.
# Xoay token: theo ADR-0031 bộ quy ước (token gốc trong kho), không làm trong script này.
# Script KHÔNG in giá trị token.
#
# CHÚ Ý: `wrangler deploy` đồng bộ ĐÈ custom domain theo `routes` trong website/wrangler.jsonc - host không khai bị GỠ.
set -euo pipefail
# Theo vị trí script, không theo thư mục đang đứng: chạy từ repo khác thì git trả gốc của repo đó (KN-0090).
# Bỏ CDPATH (cd in thêm đường dẫn hoặc nhảy chỗ khác) và lấy vị trí thật khi gọi qua symlink.
unset CDPATH
TU_THAN=$(readlink -f -- "${BASH_SOURCE[0]}")
cd -- "$(dirname -- "$TU_THAN")/.."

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
BO=cloudflare-tsumind-workers

if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
  [[ -n "${CLOUDFLARE_API_TOKEN:-}" ]] || { echo "CI: thiếu secret CLOUDFLARE_API_TOKEN (environment production)." >&2; exit 1; }
  echo "Token: tầng 0 - secret của environment production (CI)."
elif [[ "${LOTUS_TU_KHO:-}" != "$BO" ]]; then
  # Lượt gọi ngoài: bỏ token có sẵn trong môi trường (có thể của việc khác) rồi chạy lại qua kho.
  command -v tsu-kv >/dev/null || { echo "Máy chưa có tsu-kv (kho bí mật, ADR-0058) - dừng." >&2; exit 1; }
  unset CLOUDFLARE_API_TOKEN CLOUDFLARE_ACCOUNT_ID
  LOTUS_TU_KHO=$BO exec tsu-kv --tai-khoan may-agent-ghi chay "$BO" -- bash "$TU_THAN" "$@"
else
  [[ -n "${CLOUDFLARE_API_TOKEN:-}" ]] || { echo "Bó $BO thiếu CLOUDFLARE_API_TOKEN." >&2; exit 1; }
  echo "Token: tầng 1 (kho, bó $BO)."
fi
# Bó/secret có khai tài khoản thì phải trùng giá trị ghim (12.6 ý 2).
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
# Token vào curl qua stdin (-K -), không qua đối số: đối số lệnh đọc được ở /proc/<pid>/cmdline.
goi_cf() { printf 'header = "Authorization: Bearer %s"\n' "$CLOUDFLARE_API_TOKEN" | curl -fsS --max-time 30 -K - "$1"; }
# Phản hồi giữ trong biến rồi mới phân tích (không ống curl | python - Scorecard Pinned-Dependencies "downloadThenRun").
hien=$(dl=$(goi_cf "$API/workers/domains?service=lotus-share") \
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
  n=$(dz=$(goi_cf "https://api.cloudflare.com/client/v4/zones?name=$zone&account.id=$CLOUDFLARE_ACCOUNT_ID") \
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
    read -r ma dich < <(curl -s --max-time 10 -o /dev/null -w '%{http_code} %{redirect_url}\n' "https://$h/") || ma=000
    [[ "$ma" == 200 ]] && break
    [[ "$h" != "$CHINH" && ( "$ma" == 301 || "$ma" == 308 ) && "$dich" == "https://$CHINH/" ]] && break
    sleep 15
  done
  echo "  $h -> $ma${dich:+ -> $dich}"
  [[ "$ma" == 200 || ( "$h" != "$CHINH" && "$dich" == "https://$CHINH/" ) ]] || LOI=1
done
# Đường dẫn cũ (website/scripts/duong-cu.mjs, HD-0245): 301 một chặng tới trang mới, giữ chuỗi truy vấn.
SO_301=0
LAN=6   # chờ bản mới lan truyền; đã có một đường hết lượt thì các đường sau chỉ đo một lần (job CI có hạn 20 phút)
while read -r cu moi _; do
  SO_301=$((SO_301 + 1))
  dich=""
  for ((i = 1; i <= LAN; i++)); do
    read -r ma dich < <(curl -s --max-time 10 -o /dev/null -w '%{http_code} %{redirect_url}\n' "https://$CHINH$cu?thu=1") || ma=000
    [[ "$ma" == 301 && "$dich" == "https://$CHINH$moi?thu=1" ]] && break
    [[ "$i" == "$LAN" ]] || sleep 5
  done
  echo "  $cu -> $ma $dich"
  [[ "$ma" == 301 && "$dich" == "https://$CHINH$moi?thu=1" ]] || { LOI=1; LAN=1; }
done < <(grep ' 301$' website/dist/_redirects)
[[ "$SO_301" -gt 0 ]] || { echo "website/dist/_redirects không có dòng 301 nào." >&2; LOI=1; }
exit "$LOI"
