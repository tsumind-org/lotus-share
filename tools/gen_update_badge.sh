#!/usr/bin/env bash
# Sinh lại tài sản huy hiệu "bản cũ" của app (APP_INTEGRITY.md 2.6) từ bộ biểu tượng chung của bộ quy ước.
# Chạy sau khi đồng bộ quy ước đổi templates/update-badge/ hoặc sau tools/gen_icons.py (logo mới).
#   app/assets/badge/badge-update-<mức>[-hc].ico      overlay nút thanh tác vụ Windows (chép nguyên)
#   app/assets/badge/badge-update-<mức>[-hc]-64.png   huy hiệu trong app (chép nguyên)
#   app/assets/badge/tray-<mức>[-hc].ico              biểu tượng khay Windows đã ghép huy hiệu (ghep-huy-hieu.mjs)
# Cần sharp (devDependency của website/: cd website && npm ci). Test: app/test/unit/util/update_badge_test.dart.
set -euo pipefail
goc="$(cd "$(dirname "$0")/.." && pwd)"
kit="$goc/.standards/templates/update-badge"
ra="$goc/app/assets/badge"
tam="$(mktemp -d "${TMPDIR:-$HOME/.cache}/huy-hieu.XXXXXX")"
trap 'rm -rf "$tam"' EXIT

mkdir -p "$ra"
(cd "$goc/website" && node "$kit/ghep-huy-hieu.mjs" --icon "$goc/support/brand/lotus-share/logo-1024.png" --ra "$tam" --ten tray --hc)
for muc in warning critical warning-hc critical-hc; do
  install -m 644 "$tam/tray-$muc.ico" "$ra/tray-$muc.ico"
  install -m 644 "$kit/ico/badge-update-$muc.ico" "$ra/badge-update-$muc.ico"
  install -m 644 "$kit/png/badge-update-$muc-64.png" "$ra/badge-update-$muc-64.png"
done
echo "Đã sinh $ra"
