#!/bin/sh
set -eu

board_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_dir=$(CDPATH= cd -- "$board_dir/../../.." && pwd)
images=$1

# Independent 4 MiB LZ4 blocks match the vendor AR9311 U-Boot decompressor.
"$HOST_DIR/bin/lz4" -f -q -9 -B7 -BI "$images/Image" "$images/Image.lz4"
"$HOST_DIR/bin/mkimage" -A arm64 -O linux -T kernel -C lz4 \
    -a 0x20200000 -e 0x20200000 -n 'fpvOS Goggles L AR9311' \
    -d "$images/Image.lz4" "$images/kernel.uImage"
python3 "$repo_dir/boot/mkar9311img.py" \
    "$images/kernel.uImage" "$images/kernel.img"

# Enforce NAND kernel partition ceiling (6 MiB = 6291456 bytes)
[ "$(stat -c %s "$images/kernel.img")" -le 6291456 ]

# Package fpvOS update bundle for board_id=401 (Gnd / Caddx Goggles L).
# Per gehee/fpvOS, AR9311 USB/Flasher bundles use .fwu (FPVOSUP1) containing
# kernel.img + goggles-l.dtb + rootfs.cpio.uboot. We also emit a matching .img
# copy (fpvos-goggles-l.img) for on-device fpvOS SD-card updates (/mnt/sd).
version=$(cat "$TARGET_DIR/etc/fpvos-version")
python3 "$repo_dir/tools/fpvos-update/package.py" --release "$version" \
    --board goggles-l "$images" "$images/fpvos-goggles-l.fwu" --replace
"$repo_dir/boot/versioned-name.sh" "$images/fpvos-goggles-l.fwu" "$version"

cp -f "$images/fpvos-goggles-l.fwu" "$images/fpvos-goggles-l.img"
"$repo_dir/boot/versioned-name.sh" "$images/fpvos-goggles-l.img" "$version"
