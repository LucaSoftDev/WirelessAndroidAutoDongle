#!/bin/sh
set -eu

BOARD_NAME=${BOARD_NAME:-orangepizero3}
SOURCE_DIR=/app/buildroot
BUILDROOT_DIR=/tmp/buildroot-${BOARD_NAME}
OUTPUT_DIR=/app/buildroot/output/${BOARD_NAME}
DOWNLOAD_DIR=/app/buildroot/dl

rm -rf "${BUILDROOT_DIR}"
mkdir -p "${BUILDROOT_DIR}"

# The Windows checkout is mounted into Docker with CRLF in Buildroot's Kconfig
# files. Exporting the pinned submodule from Git gives the Linux container its
# canonical LF blobs without rewriting or dirtying the user's submodule.
git -c safe.directory="${SOURCE_DIR}" -C "${SOURCE_DIR}" \
	archive --format=tar HEAD | tar -xf - -C "${BUILDROOT_DIR}"

make -C "${BUILDROOT_DIR}" \
	BR2_EXTERNAL=/app/aa_wireless_dongle \
	BR2_DL_DIR="${DOWNLOAD_DIR}" \
	${BUILDROOT_MAKE_FLAGS:-} \
	O="${OUTPUT_DIR}" \
	"${BOARD_NAME}_defconfig"

if [ "${BUILDROOT_CONFIG_ONLY:-0}" = 1 ]; then
	exit 0
fi

make -C "${BUILDROOT_DIR}" BR2_DL_DIR="${DOWNLOAD_DIR}" \
	${BUILDROOT_MAKE_FLAGS:-} O="${OUTPUT_DIR}"
mkdir -p /app/images
cp "${OUTPUT_DIR}/images/sdcard.img" "/app/images/sdcard-${BOARD_NAME}.img"
