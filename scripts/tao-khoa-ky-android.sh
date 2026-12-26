#!/usr/bin/env bash
#
# tao-khoa-ky-android.sh - CHỦ DỰ ÁN chạy trong cửa sổ terminal thật (docs/adr/0008-khoa-ky-android-moi.md).
#
#   ./scripts/tao-khoa-ky-android.sh
#
# 1. Tạo khoá ký APK mới cho tên gói com.tsumind.lotusshare. Khoá cũ (Environment `ky-android`) không bị đụng tới.
# 2. Đóng khoá + mật khẩu vào MỘT tệp mã hoá bằng `age -p`, rồi mở thử lại để chắc mật khẩu sao lưu đúng.
# Nạp khoá vào Environment `release`: `tools/day-khoa-ky-android.sh`, sau khi đã chép tệp sao lưu ra ngoài máy.
#
# Dừng giữa chừng thì chạy lại: script làm tiếp với khoá đã tạo, không tạo khoá thứ hai. Không in khoá hay mật khẩu.
set -euo pipefail
set +x
umask 077

REPO="tsumind-org/lotus-share"
MOI_TRUONG="release"
ALIAS="lotus-share"
TAI_KHOAN="${TAI_KHOAN:-tsumind-tsudev}"
KHO="$HOME/.config/lotus-share/keys/android-release-2026.p12"
MAT_KHAU="$HOME/.config/tsumind/lotus-share-android-2026.env"
GOI="$HOME/.config/lotus-share/sao-luu/lotus-share-khoa-android-2026.age"

dung() { echo "DỪNG: $*" >&2; exit 1; }
buoc() { printf '\n== %s\n' "$*"; }

[[ $# -eq 0 ]] || dung "script không nhận tham số"
[[ -t 0 && -t 1 ]] || dung "mở cửa sổ terminal riêng rồi chạy (không chạy bằng dấu ! trong Claude, không qua ống)"

for c in gh age openssl sha256sum; do command -v "$c" >/dev/null || dung "thiếu lệnh $c"; done
KEYTOOL="$(command -v keytool || true)"
[[ -n "$KEYTOOL" ]] || KEYTOOL="$HOME/.cache/lotus-tmp/jre21/jdk/bin/keytool"
[[ -x "$KEYTOOL" ]] || dung "không thấy keytool (JDK)"
GH_TOKEN="$(gh auth token --user "$TAI_KHOAN" 2>/dev/null)" || dung "gh chưa đăng nhập tài khoản $TAI_KHOAN"
export GH_TOKEN
[[ "$(gh api "repos/$REPO" --jq .permissions.admin 2>/dev/null)" == true ]] || dung "$TAI_KHOAN không phải admin của $REPO"
da_co="$(gh secret list -R "$REPO" --env "$MOI_TRUONG" --json name --jq '.[].name' 2>/dev/null)" || dung "không đọc được danh sách secret của $MOI_TRUONG"
if grep -q '^ANDROID_KEYSTORE' <<<"$da_co" && [[ ! -f "$KHO" ]]; then
  dung "Environment $MOI_TRUONG đã có khoá Android mà máy này không có tệp khoá - không ghi đè, báo agent"
fi

TAM="$(mktemp -d)"
don() { rm -rf "$TAM"; unset ANDROID_KEYSTORE_PASSWORD; }
trap don EXIT
trap 'exit 130' INT TERM

van_tay() { "$KEYTOOL" -exportcert -keystore "$1" -storetype PKCS12 -storepass:env ANDROID_KEYSTORE_PASSWORD -alias "$ALIAS" 2>/dev/null | sha256sum | cut -d' ' -f1; }

buoc "1/2 Khoá ký"
if [[ -f "$KHO" && -f "$MAT_KHAU" ]]; then
  echo "Đã có khoá tạo ở lần chạy trước, làm tiếp với khoá đó."
elif [[ -e "$KHO" || -e "$MAT_KHAU" ]]; then
  dung "chỉ có một trong hai tệp $KHO và $MAT_KHAU - không ghi đè, báo agent"
else
  read -r -p "Tạo khoá ký Android mới cho Lotus Share? Gõ C rồi Enter để tiếp tục: " tl
  [[ "$tl" == [cC] ]] || dung "chưa tạo gì"
  install -d -m 700 "$HOME/.config/lotus-share" "$(dirname "$KHO")" "$(dirname "$MAT_KHAU")"
  ANDROID_KEYSTORE_PASSWORD="$(openssl rand -hex 32)"
  export ANDROID_KEYSTORE_PASSWORD
  "$KEYTOOL" -genkeypair -keystore "$TAM/kho" -storetype PKCS12 -storepass:env ANDROID_KEYSTORE_PASSWORD -alias "$ALIAS" \
    -keyalg RSA -keysize 4096 -sigalg SHA256withRSA -validity 10950 -dname "CN=Lotus Share, O=TsuMIND, C=VN" >/dev/null 2>&1 \
    || dung "keytool không tạo được khoá"
  printf 'ANDROID_KEYSTORE_PASSWORD=%s\nANDROID_KEY_ALIAS=%s\nANDROID_KEYSTORE=%s\n' "$ANDROID_KEYSTORE_PASSWORD" "$ALIAS" "$KHO" > "$TAM/mat-khau"
  install -m 600 "$TAM/kho" "$KHO"
  install -m 600 "$TAM/mat-khau" "$MAT_KHAU"
  echo "Đã tạo khoá."
fi
set -a
# shellcheck disable=SC1090
. "$MAT_KHAU"
set +a
[[ -n "${ANDROID_KEYSTORE_PASSWORD:-}" ]] || dung "$MAT_KHAU không có mật khẩu"
"$KEYTOOL" -list -keystore "$KHO" -storetype PKCS12 -storepass:env ANDROID_KEYSTORE_PASSWORD -alias "$ALIAS" >/dev/null 2>&1 \
  || dung "không mở được khoá bằng mật khẩu đã lưu"
VAN_TAY="$(van_tay "$KHO")"
[[ "$VAN_TAY" =~ ^[0-9a-f]{64}$ ]] || dung "không đọc được vân tay chứng thư"

buoc "2/2 Tệp sao lưu mã hoá"
if [[ ! -f "$GOI" ]]; then
  install -d -m 700 "$(dirname "$GOI")"
  cat <<'EOF'
Đặt một MẬT KHẨU SAO LƯU. Cất nó vào trình quản lý mật khẩu NGAY BÂY GIỜ, tên "Lotus Share - khoá Android 2026".
Mất mật khẩu này thì các bản sao lưu không mở được. Sau khi đặt, script hỏi lại một lần để thử mở.
EOF
  install -m 600 "$KHO" "$TAM/android-release-2026.p12"
  install -m 600 "$MAT_KHAU" "$TAM/lotus-share-android-2026.env"
  tar -C "$TAM" -cf "$TAM/goi.tar" android-release-2026.p12 lotus-share-android-2026.env
  age -p -o "$TAM/goi.age" "$TAM/goi.tar" || dung "age không mã hoá được (hai lần gõ mật khẩu phải giống nhau)"
  echo "Gõ lại mật khẩu sao lưu vừa đặt (thử mở):"
  age -d -o "$TAM/thu.tar" "$TAM/goi.age" || dung "không mở được tệp sao lưu - chạy lại script để đặt mật khẩu khác"
  mkdir "$TAM/thu"
  tar -C "$TAM/thu" -xf "$TAM/thu.tar"
  cmp -s "$TAM/thu/android-release-2026.p12" "$KHO" && cmp -s "$TAM/thu/lotus-share-android-2026.env" "$MAT_KHAU" \
    || dung "tệp sao lưu mở ra khác khoá gốc"
  install -m 600 "$TAM/goi.age" "$GOI"
  echo "Tệp sao lưu mở lại được, nội dung khớp."
else
  echo "Đã có tệp sao lưu từ lần chạy trước."
fi
BAM="$(sha256sum "$GOI" | cut -d' ' -f1)"

# Bản để chép đi: Downloads của Windows nếu có. Tệp đã mã hoá nên nằm trên ổ Windows được.
DUA_RA="$GOI"
if command -v powershell.exe >/dev/null && command -v wslpath >/dev/null; then
  nha="$(powershell.exe -NoProfile -NonInteractive -Command '[Environment]::GetFolderPath("UserProfile")' </dev/null 2>/dev/null | tr -d '\r\n' || true)"
  if [[ -n "$nha" ]] && tai="$(wslpath -u "$nha" 2>/dev/null)/Downloads" && [[ -d "$tai" ]]; then
    DUA_RA="$tai/$(basename "$GOI")"
    cp "$GOI" "$DUA_RA"
  fi
fi
hien="$DUA_RA"
[[ "$DUA_RA" == /mnt/* ]] && hien="$(wslpath -w "$DUA_RA")"

cat <<EOF

XONG phần tạo khoá. Vân tay chứng thư (công khai): $VAN_TAY
Tệp sao lưu đã mã hoá: $hien
Chép tệp này ra ngoài máy (kho trực tuyến, USB), rồi tải về lại và so SHA-256 với: $BAM
Ghim vân tay ở UpdateInstaller.kt và tools/day-khoa-ky-android.sh, rồi chạy tools/day-khoa-ky-android.sh để nạp khoá.
EOF
