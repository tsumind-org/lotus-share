#!/usr/bin/env bash
# Cổng cài theo người dùng + cập nhật một chạm (APP_INTEGRITY.md 8.1, phiếu HD-0068) - chặn phát hành.
#
# Bộ quy ước liệt kê `scripts/check-install-update.sh` trong .standards/MANIFEST.sha256 nhưng chưa chép vào gói đồng bộ
# (thiếu trong sync-scripts.list - phiếu LO gửi tsumind-standards). Có bản trong .standards/ thì chạy bản đó; chưa có thì
# tải đúng commit đã ghim ở .standards-version và chỉ chạy khi SHA-256 trùng dòng trong MANIFEST.sha256 đã commit.
# Gỡ nhánh tải khi bộ quy ước đã đồng bộ tệp này.
set -euo pipefail
cd "$(dirname "$0")/.."

CONG=.standards/scripts/check-install-update.sh
if [[ -f "$CONG" ]]; then
  exec bash "$CONG" --root .
fi

repo=$(sed -n 's/^repo=//p' .standards-version)
commit=$(sed -n 's/^commit=//p' .standards-version)
[[ "$repo" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ && "$commit" =~ ^[0-9a-f]{40}$ ]] \
  || { echo "LỖI: .standards-version thiếu repo/commit hợp lệ" >&2; exit 1; }
can=$(awk '$2 == "scripts/check-install-update.sh" {print $1}' .standards/MANIFEST.sha256)
[[ "$can" =~ ^[0-9a-f]{64}$ ]] || { echo "LỖI: MANIFEST.sha256 không có check-install-update.sh" >&2; exit 1; }

tam=$(mktemp -d)
trap 'rm -rf "$tam"' EXIT
curl -fsSL --proto '=https' --max-time 60 -o "$tam/cong.sh" \
  "https://raw.githubusercontent.com/$repo/$commit/scripts/check-install-update.sh"
co=$(sha256sum "$tam/cong.sh" | cut -d' ' -f1)
[[ "$co" == "$can" ]] || { echo "LỖI: check-install-update.sh tải về lệch MANIFEST.sha256 ($co)" >&2; exit 1; }
bash "$tam/cong.sh" --root .
