#!/usr/bin/env bash
# Experimental offline UZ801 rootfs preparation. Linux/WSL2 with loop support.
set -euo pipefail
cd -- "$(dirname -- "$0")"
[[ $EUID == 0 ]] || { echo "Run with sudo in Linux/WSL2"; exit 1; }
for tool in simg2img img2simg mount umount blkid python3 e2fsck; do
    command -v "$tool" >/dev/null || { echo "Missing tool: $tool"; exit 1; }
done
[[ -s system.img && -d modem_original && ! -e system-local.img ]] || { echo "Need system.img, modem_original and no existing system-local.img"; exit 1; }
# Only the known B03 file layout is accepted until more variants are tested.
files=(mba.mbn modem.mdt modem.b{00,01,02,03,04,05,08,10,11,13,14,15,16,17,18,19,22,23,24,25})
for f in "${files[@]}"; do
    [[ -f modem_original/$f && -s modem_original/$f && ! -L modem_original/$f ]] || { echo "Invalid or missing $f"; exit 1; }
done
[[ $(find modem_original -mindepth 1 -maxdepth 1 | wc -l) -eq ${#files[@]} ]] || { echo "Unexpected files in modem_original"; exit 1; }
tmp=$(mktemp -d)
mounted=0
cleanup() {
    if [[ $mounted == 1 ]]; then umount "$tmp/root" || { echo "Unmount failed; retained $tmp"; return; }; fi
    rm -rf -- "$tmp"
}
trap cleanup EXIT
mkdir "$tmp/root"
simg2img system.img "$tmp/root.img"
[[ $(blkid -p -s TYPE -o value "$tmp/root.img") == ext4 ]] || { echo "Not ext4"; exit 1; }
mount -o loop,nosuid,nodev,noexec "$tmp/root.img" "$tmp/root"
mounted=1
fw="$tmp/root/lib/firmware"
[[ -d "$fw" && ! -L "$fw" && -f "$fw/modem.mdt" && -f "$fw/mba.mbn" && ! -L "$tmp/root/lib" ]] || { echo "Unexpected rootfs layout"; exit 1; }
grep -Eq '(^|[^[:alnum:]])(openstick-uz801|yiming,uz801-v3)([^[:alnum:]]|$)' "$tmp/root/etc/board.json" "$tmp/root/etc/openwrt_release" 2>/dev/null || { echo "Cannot verify UZ801 identity in image; stop."; exit 1; }
read -r -p "Confirm this is your own UZ801 modem backup (type IMPORT): " answer
[[ $answer == IMPORT ]] || exit 1
find "$fw" -maxdepth 1 -name 'modem.b[0-9][0-9]' -delete
rm -f -- "$fw/mba.mbn" "$fw/modem.mdt"
for f in "${files[@]}"; do
    install -m 0644 "modem_original/$f" "$fw/$f"
    cmp "modem_original/$f" "$fw/$f"
done
sync
umount "$tmp/root"
mounted=0
e2fsck -fn "$tmp/root.img"
img2simg "$tmp/root.img" "$tmp/system-local.img"
simg2img "$tmp/system-local.img" "$tmp/check.img"
cmp "$tmp/root.img" "$tmp/check.img"
# Preserve original image; local output is fastboot-only, without OpenWrt metadata.
cp -- "$tmp/system-local.img" system-local.img
sha256sum system-local.img
echo "Local image created. Do not publish. Not tested on hardware."
