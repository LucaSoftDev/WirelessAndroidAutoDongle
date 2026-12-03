# Building Wireless Android Auto Dongle

This repository contains a docker setup to make the build process easy.

If you choose to build without Docker, refer [the Buildroot user manual
](https://buildroot.org/downloads/manual/manual.html) for more details on dependencies and setup.

## Clone
```shell
$ git clone --recurse-submodules https://github.com/nisargjhaveri/WirelessAndroidAutoDongle
```

## Build with Docker
```shell
$ docker compose run --rm rpi4 # See docker-compose.yml for available options.
```

You can use `rpi0w`, `rpi02w`, `rpi3a` or `rpi4` to build and generate an sdcard image. Once the build is successful, it'll copy the generated sdcard image in `images/` directory.

You can also use the `bash` service for more control over the build process and experimentation.

```shell
$ docker compose run --rm bash
```

### Orange Pi Zero 3 (experimental Buildroot port)

Initialize the Buildroot submodule and build the ARM64 image with Docker:

```sh
git submodule update --init buildroot
docker compose run --rm --build opi3
```

The image is copied to `images/sdcard-orangepizero3.img`; this command does not
write an SD card. The first build downloads the Buildroot toolchain, Linux 6.12,
the H618 boot chain, the UWE5622 driver/firmware repositories and Orange Pi's
Bluetooth HCI helper, so it needs network access and several gigabytes of free
disk space. Inspect `aa_wireless_dongle/board/orangepizero3/README.md` before
using the image: it is an experimental Buildroot target and still requires
physical validation of AOA, radio startup, car power behavior and recovery from
abrupt power cuts.

## Build with manual setup
Once you have a recursive clone, you can manually build using the following set of commands.

```shell
$ cd buildroot
$ make BR2_EXTERNAL=../aa_wireless_dongle/ O=output/rpi0w raspberrypi0w_defconfig # Change output and defconfig for your board
$ cd output/rpi0w
$ make
```

When successful, this should generate the sd card image at `images/sdcard.img` in your output directory. See the "Install and Run" instructions above to use this image.

Use one of the following defconfig for the board you intend to use:
- `raspberrypi0w_defconfig` - Raspberry Pi Zero W
- `raspberrypizero2w_defconfig` - Raspberry Pi Zero 2 W
- `raspberrypi3a_defconfig` - Raspberry Pi 3A+
- `raspberrypi4_defconfig` - Raspberry Pi 4
- `orangepizero3_defconfig` - Orange Pi Zero 3 (experimental)
