# Orange Pi Zero 3 Buildroot image (experimental)

This target reuses the original `aawgd` and `umtprd` packages, the project's
Android Accessory kernel patches, the mainline H618 device tree, Armbian's
UWE5622 driver/firmware and Orange Pi's published `hciattach_opi` helper. The
daemon remains a byte-forwarding proxy; the Buildroot image does not transcode
audio or video.

## Build

From the repository root, initialize the Buildroot submodule and run:

```sh
git submodule update --init buildroot
docker compose run --rm --build opi3
```

The output image is `images/sdcard-orangepizero3.img`. The build only creates an
image; it does not flash removable media. On Linux or WSL, the equivalent
manual build is:

```sh
cd buildroot
make BR2_EXTERNAL=../aa_wireless_dongle O=output/orangepizero3 orangepizero3_defconfig
make O=output/orangepizero3
```

For headless SSH access on first boot, place a **public** key in
`aa_wireless_dongle/board/orangepizero3/rootfs_overlay/root/.ssh/authorized_keys`
before building. That user-specific path is Git-ignored. The private key must
stay on the development computer and is never included in the image. Without a
key, use the serial console on the board's debug UART.

The first build downloads and compiles the toolchain, Linux 6.12.20, ATF, U-Boot,
the UWE5622 external modules, and the user-space packages. Expect a large
download and multiple gigabytes of build output.

## Image layout and behavior

- Hidden sunxi bootloader area followed by a GPT partition table.
- 64 MiB FAT partition labeled `WirelessAA`, containing kernel, DTB, extlinux
  configuration and editable `aawgd.conf`.
- Journaled ext4 root filesystem.
- SysV/BusyBox init loads UWE5622 modules, starts the Bluetooth HCI transport,
  BlueZ without the SAP plugin, hostapd, DHCP, USB ConfigFS/AOA, `umtprd`, and
  `aawgd`.
- The AP defaults to generic SSID `AAWirelessDongle`, Brazil regulatory
  domain and 5 GHz channel 36. `AAWG_CONNECTION_STRATEGY=1` lets the phone
  establish the Bluetooth/Wi-Fi path before the head unit's AOA transition.
- Logs are written on the persistent ext4 root filesystem. The filesystem is
  journaled but abrupt power removal still requires endurance testing.

## Firmware licensing

The firmware package fetches only the required UWE5622 files from a pinned
Armbian firmware revision. Armbian identifies some firmware as proprietary and
limits redistribution; the Orange Pi HCI helper is a prebuilt proprietary
binary from the Orange Pi build repository. Review those upstream terms before
redistributing a generated image. Neither binary firmware nor the helper is
copied into this source repository.

## Validation status

The Buildroot build and image checks pass, but build success is not proof that
the image boots or that the car accepts AOA.
The running Armbian system has validated the physical USB-C data path, H618
UDC, radio drivers, 5 GHz AP and end-to-end Android Auto. The Buildroot image
still needs separate board tests for first boot, all services, phone pairing,
AOA transition, vehicle operation, abrupt power cuts and recovery. Do not mark
those tests complete based on the Armbian results.
