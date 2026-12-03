#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
BOOT_DIR="${BINARIES_DIR}/opi3-boot"

rm -rf "${BOOT_DIR}"
mkdir -p "${BOOT_DIR}/extlinux"
cp "${BINARIES_DIR}/Image" "${BOOT_DIR}/Image"
cp "${BINARIES_DIR}/allwinner/sun50i-h618-orangepi-zero3.dtb" \
	"${BOOT_DIR}/sun50i-h618-orangepi-zero3.dtb"
cp "${TARGET_DIR}/boot/extlinux/extlinux.conf" "${BOOT_DIR}/extlinux/extlinux.conf"
cp "${BINARIES_DIR}/aawgd.conf" "${BOOT_DIR}/aawgd.conf"

support/scripts/genimage.sh "$@"
