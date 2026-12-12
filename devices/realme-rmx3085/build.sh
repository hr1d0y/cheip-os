#!/bin/sh
# Builds the Realme 8 kernel and device package with pmbootstrap.
# The release runs it with cheip-shell and postmarketos-ui-cheip already in
# $APORTS/cheip; run by hand, it only needs pmbootstrap init done once.
set -e
D=$(dirname "$(readlink -f "$0")")
APORTS=$(pmbootstrap config aports)
K="$APORTS/device/testing/linux-postmarketos-mediatek-mt6785"

mkdir -p "$APORTS/device/testing"
rm -rf "$K" "$APORTS/device/testing/device-realme-rmx3085"
cp -r "$D/pmaports/device-realme-rmx3085" "$D/pmaports/linux-postmarketos-mediatek-mt6785" "$APORTS/device/testing/"
cp "$D/kernel/mt6785-realme-rmx3085.dts" "$K/"

pmbootstrap checksum linux-postmarketos-mediatek-mt6785 device-realme-rmx3085
pmbootstrap build --arch aarch64 linux-postmarketos-mediatek-mt6785 device-realme-rmx3085
