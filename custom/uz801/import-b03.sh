#!/usr/bin/env bash
# Local or authorized private build only. Run from OpenWrt source root.
set -euo pipefail
archive=$(realpath "${1:?Usage: import-b03.sh /path/to/modem_original.7z}")
grep -qx 'CONFIG_TARGET_msm89xx_msm8916_DEVICE_openstick-uz801=y' .config
printf '%s  %s\n' '065caf6f1704b8638fbfddb38b6303c258fbee3338063d04450d7432f43570df' "$archive" | sha256sum -c -
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
7z x -y "-o$tmp" "$archive" >/dev/null
src="$tmp/modem_original"
files=(mba.mbn modem.mdt modem.b{00,01,02,03,04,05,08,10,11,13,14,15,16,17,18,19,22,23,24,25})
for f in "${files[@]}"; do
    test -s "$src/$f"
    test ! -L "$src/$f"
done
test "$(find "$tmp" -type f | wc -l)" -eq "${#files[@]}"
for f in "${files[@]}"; do
    install -Dm644 "$src/$f" "files/lib/firmware/$f"
done
echo "B03 firmware overlay prepared; verify final image before flashing."
