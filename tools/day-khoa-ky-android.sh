#!/usr/bin/env bash
# lotus-share: đẩy khóa ký Android MỚI (com.tsumind.lotusshare, ADR-0008) lên Environment `release` của repo (chỉ thẻ v*, có người duyệt).
# Cần quyền admin repo. KHÔNG đặt ở secret cấp repo: workflow trên nhánh bất kỳ sẽ đọc được.
# Khóa nằm NGOÀI repo: ~/.config/lotus-share/keys/android-release-2026.p12 (0600, thư mục 0700). Không bao giờ commit khóa.
# Mật khẩu ở NƠI KHÁC khóa (MH1, SECURITY_BASELINE 12.2): ~/.config/tsumind/lotus-share-android-2026.env (0600, KEY=VALUE)
#   ANDROID_KEYSTORE_PASSWORD=...   ANDROID_KEY_ALIAS=lotus-share   ANDROID_KEYSTORE=<đường dẫn .p12>
# Mật khẩu chỉ đi qua biến môi trường/stdin, không qua argv, không in ra.
#   ./tools/day-khoa-ky-android.sh
set -euo pipefail
ENV_FILE="${LOTUS_SHARE_ANDROID_ENV:-$HOME/.config/tsumind/lotus-share-android-2026.env}"
R="tsumind-org/lotus-share"
# JDK trên máy dell không nằm trong PATH.
PATH="$PATH:$HOME/.cache/lotus-tmp/jre21/jdk/bin"
E="release"

test -f "$ENV_FILE" || { echo "Thiếu $ENV_FILE" >&2; exit 1; }
case "$(stat -c '%a' "$ENV_FILE")" in 600|400) ;; *) echo "DỪNG: $ENV_FILE phải quyền 600" >&2; exit 1 ;; esac
set -a; . "$ENV_FILE"; set +a
: "${ANDROID_KEYSTORE:=$HOME/.config/lotus-share/keys/android-release-2026.p12}"
: "${ANDROID_KEY_ALIAS:=lotus-share}"
test -n "${ANDROID_KEYSTORE_PASSWORD:-}" || { echo "Thiếu ANDROID_KEYSTORE_PASSWORD trong $ENV_FILE" >&2; exit 1; }
test -f "$ANDROID_KEYSTORE" || { echo "Thiếu $ANDROID_KEYSTORE" >&2; exit 1; }
case "$(readlink -f "$ANDROID_KEYSTORE")" in /mnt/*) echo "DỪNG: keystore nằm trên ổ Windows (/mnt) - không giữ được quyền 600" >&2; exit 1 ;; esac
[ "$(dirname "$(readlink -f "$ENV_FILE")")" != "$(dirname "$(readlink -f "$ANDROID_KEYSTORE")")" ] \
  || { echo "DỪNG: mật khẩu và keystore cùng thư mục" >&2; exit 1; }

# Ghim: chứng thư phải khớp vân tay đã công bố (docs/vi/PHAT-HANH.md mục 3) trước khi đẩy.
WANT="cbc4239d29c0f27b31576e58ea978b60ae63784cd18fb89123542af7b4c0f01c"
GOT=$(keytool -list -v -keystore "$ANDROID_KEYSTORE" -storepass:env ANDROID_KEYSTORE_PASSWORD -alias "$ANDROID_KEY_ALIAS" \
  | grep -m1 'SHA256:' | sed 's/.*SHA256: *//; s/://g' | tr 'A-F' 'a-f')
[ "$GOT" = "$WANT" ] || { echo "DỪNG: vân tay chứng thư keystore không khớp vân tay đã công bố" >&2; exit 1; }

base64 -w0 "$ANDROID_KEYSTORE" | gh secret set ANDROID_KEYSTORE_BASE64 -R "$R" --env "$E"
printf '%s' "$ANDROID_KEYSTORE_PASSWORD" | gh secret set ANDROID_KEYSTORE_PASSWORD -R "$R" --env "$E"
gh secret list -R "$R" --env "$E"
echo "Xong. SHA-256 chứng thư APK (công bố trên trang Tải về để người dùng đối chiếu): $GOT"
