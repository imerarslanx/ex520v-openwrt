#!/bin/sh
# Builds OpenWrt for the TP-Link EX520v from pinned upstream sources plus the
# device support patch in patches/. Output: openwrt/bin/targets/mediatek/filogic/
#
# Usage: ./build.sh [jobs]

set -e

OPENWRT_URL=https://github.com/openwrt/openwrt.git
OPENWRT_COMMIT=7ecfc32fa17dc956de4b4b617a49c2c08bfd9c81   # OpenWrt main, 2027-01-01

TOP=$(cd "$(dirname "$0")" && pwd)
JOBS="${1:-$(nproc)}"

if [ ! -d "$TOP/openwrt/.git" ]; then
	git clone "$OPENWRT_URL" "$TOP/openwrt"
fi
cd "$TOP/openwrt"
git fetch -q "$OPENWRT_URL" main
git checkout -q "$OPENWRT_COMMIT"
git checkout -q -B ex520v
git -c user.name=build -c user.email=build@localhost am -q "$TOP"/patches/*.patch

cp "$TOP/config/feeds.conf" feeds.conf
./scripts/feeds update -a
./scripts/feeds install -a

# Backport the single upstream feed fix needed by this pinned OpenWrt/packages
# combination. Keep the packages feed pin unchanged.
git apply --check --directory=feeds/packages/utils/sane-backends "$TOP/patches/packages/0001-sane-backends-scanner-gid.patch"
git apply --directory=feeds/packages/utils/sane-backends "$TOP/patches/packages/0001-sane-backends-scanner-gid.patch"
git apply --check --directory=feeds/packages/multimedia/tvheadend "$TOP/patches/packages/0002-tvheadend-dvb-gid.patch"
git apply --directory=feeds/packages/multimedia/tvheadend "$TOP/patches/packages/0002-tvheadend-dvb-gid.patch"

cp "$TOP/config/ex520v.diffconfig" .config
make defconfig

rm -rf files
cp -R "$TOP/files" files

make -j"$JOBS" download
make -j"$JOBS" world
ls -l bin/targets/mediatek/filogic/
