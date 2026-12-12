#!/bin/sh
# Quick device tree loop for the Realme 8, without a kernel rebuild:
# compiles kernel/mt6785-realme-rmx3085.dts against a kernel tree (only its
# include/ and arch/arm64/boot/dts/mediatek/ are needed) and repacks a
# boot.img from CI (kernel + ramdisk) with the new dtb, the stock lk layout
# and the AVB footer Realme's lk needs before it loads boot at all.
#
#   sh repack-boot.sh <kernel tree> <boot.img from CI> <out.img> [cmdline]
#
# Needs: clang (cpp), dtc, python3, openssl, and in $TOOLS: mkbootimg.py,
# unpack_bootimg.py, avbtool.py and an RSA 2048 key (testkey_rsa2048.pem).
# Any key works while the bootloader is unlocked (orange state).
set -e
D=$(cd "$(dirname "$0")/.." && pwd)
KT=$(cd "$1" && pwd)
IN=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
OUT=$(cd "$(dirname "$3")" && pwd)/$(basename "$3")
CMDLINE=${4:-"bootopt=64S3,32N2,64N2"}
TOOLS=${TOOLS:-$D/tools/bin}
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

DTS="$D/kernel/mt6785-realme-rmx3085.dts"
cp "$DTS" "$KT/arch/arm64/boot/dts/mediatek/"
clang -E -P -nostdinc -undef -D__DTS__ -x assembler-with-cpp \
	-I "$KT/include" -I "$KT/arch/arm64/boot/dts/mediatek" \
	"$KT/arch/arm64/boot/dts/mediatek/mt6785-realme-rmx3085.dts" -o "$W/dts.pp"
dtc -q -@ -I dts -O dtb -o "$W/dtb" "$W/dts.pp"
echo "dtb: $(wc -c < "$W/dtb") bytes"

python3 -I "$TOOLS/unpack_bootimg.py" --boot_img "$IN" --out "$W/in" >/dev/null
# keep the pmOS root partition UUIDs from the CI image's command line
# (or set UUIDS to those of the rootfs already on the phone)
UUIDS=${UUIDS:-$(python3 -I "$TOOLS/unpack_bootimg.py" --boot_img "$IN" --out "$W/x" |
	sed -n 's/^command line args: //p' | tr ' ' '\n' | grep '^pmos_' | tr '\n' ' ')}
echo '/dts-v1/;/{};' | dtc -q -I dts -O dtb -o "$W/empty.dtb"

(cd "$TOOLS" && python3 -I mkbootimg.py --header_version 2 \
	--kernel "$W/in/kernel" --ramdisk "$W/in/ramdisk" --dtb "$W/dtb" \
	--recovery_dtbo "$W/in/recovery_dtbo" \
	--base 0x40000000 --kernel_offset 0x00080000 \
	--ramdisk_offset 0x07c80000 --tags_offset 0x0bc80000 \
	--dtb_offset 0x0bc80000 --pagesize 2048 \
	--os_version 12.0.0 --os_patch_level 2024-07 \
	--cmdline "$CMDLINE $UUIDS" -o "$OUT")
python3 -I "$TOOLS/avbtool.py" add_hash_footer --image "$OUT" \
	--partition_name boot --partition_size 33554432 \
	--algorithm SHA256_RSA2048 --key "$TOOLS/testkey_rsa2048.pem"
cp "$W/dtb" "${OUT%.img}.dtb"
echo "boot: $OUT"
