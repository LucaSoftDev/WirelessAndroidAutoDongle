#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
EXTERNAL_DIR=$(CDPATH= cd -- "${SCRIPT_DIR}/../.." && pwd)
PARTUUID=$(cat /proc/sys/kernel/random/uuid)

# Keep SSH reachable on a headless first boot when a local public key was
# supplied in the board overlay. Private keys are never included in the image.
if [ -s "${TARGET_DIR}/root/.ssh/authorized_keys" ]; then
	chmod 0700 "${TARGET_DIR}/root/.ssh"
	chmod 0600 "${TARGET_DIR}/root/.ssh/authorized_keys"
fi

# Keep a user-editable copy on the FAT boot partition. The rootfs path is a
# symlink; board-specific rcS mounts FAT before reading the shared config.
mkdir -p "${BINARIES_DIR}/extlinux" "${TARGET_DIR}/boot/extlinux"
cp "${TARGET_DIR}/etc/aawgd.conf" "${BINARIES_DIR}/aawgd.conf"
rm -f "${TARGET_DIR}/etc/aawgd.conf"
ln -s /boot/aawgd.conf "${TARGET_DIR}/etc/aawgd.conf"

cat > "${TARGET_DIR}/boot/extlinux/extlinux.conf" <<EOF
LABEL default
  MENU LABEL Wireless Android Auto (Orange Pi Zero 3)
  LINUX /Image
  FDT /sun50i-h618-orangepi-zero3.dtb
  APPEND root=PARTUUID=${PARTUUID} rootwait rootfstype=ext4 console=ttyS0,115200 earlycon panic=10
EOF

sed "s/@ROOTFS_PARTUUID@/${PARTUUID}/g" \
	"${EXTERNAL_DIR}/board/orangepizero3/genimage.cfg.in" \
	> "${BINARIES_DIR}/genimage.cfg"
printf '%s\n' "${PARTUUID}" > "${BINARIES_DIR}/rootfs-partuuid"
