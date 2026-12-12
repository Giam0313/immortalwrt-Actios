#!/usr/bin/env bash
# Run from OpenWrt source root before make defconfig.
set -euo pipefail
grep -qx 'CONFIG_TARGET_msm89xx_msm8916_DEVICE_openstick-uz801=y' .config
sms_ref=322392909e046c172f06e8dfff8a956b9ede4bbb
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
git init -q "$tmp/sms"
git -C "$tmp/sms" fetch --depth=1 https://github.com/4IceG/luci-app-sms-manager.git "$sms_ref"
git -C "$tmp/sms" checkout --detach FETCH_HEAD
test -f "$tmp/sms/luci-app-sms-manager/Makefile"
# Prefer pinned source over any feed symlink of the same package.
find package/feeds -type l -name luci-app-sms-manager -delete
mkdir -p package/custom
cp -a "$tmp/sms/luci-app-sms-manager" package/custom/
for pkg in luci-app-ttyd ttyd luci-i18n-ttyd-zh-cn luci-app-sms-manager luci-i18n-sms-manager-zh-cn; do
    sed -i -e "/^CONFIG_PACKAGE_${pkg}=/d" -e "/^# CONFIG_PACKAGE_${pkg} is not set$/d" .config
    printf 'CONFIG_PACKAGE_%s=y\n' "$pkg" >> .config
done
# Match the tested standalone ttyd version, using the official release checksum list.
url=https://github.com/tsl0922/ttyd/releases/download/1.7.7
curl --fail --location --retry 3 "$url/ttyd.aarch64" -o "$tmp/ttyd.aarch64"
curl --fail --location --retry 3 "$url/SHA256SUMS" -o "$tmp/SHA256SUMS"
(cd "$tmp"; awk '$2=="ttyd.aarch64" || $2=="*ttyd.aarch64" || $2=="./ttyd.aarch64" {print $1 "  ttyd.aarch64"}' SHA256SUMS > ttyd.sha256; test -s ttyd.sha256; sha256sum -c ttyd.sha256)
install -Dm755 "$tmp/ttyd.aarch64" files/usr/bin/ttyd
chmod 755 files/etc/uci-defaults/99-uz801-custom
