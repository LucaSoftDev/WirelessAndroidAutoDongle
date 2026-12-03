# Development progress

Date: 2026-12-03

## Buildroot Orange Pi Zero 3 target (image built; hardware validation pending)

- Reused the existing Buildroot submodule and its H618 Orange Pi Zero 3 boot
  chain/device-tree support rather than creating a separate bootloader port.
- Added `orangepizero3_defconfig`, an H618 kernel fragment, a GPT image layout
  with a PC-editable FAT configuration partition and journaled ext4 rootfs,
  and board-specific BusyBox/SysV startup scripts.
- Added pinned external packages for the Armbian UWE5622 modules and radio
  firmware, plus Orange Pi's published `hciattach_opi` helper. Firmware blobs
  and the helper are fetched from upstream and are not vendored in this repo;
  upstream redistribution terms need to be honored.
- Reused the project's AOA patches, aawgd and umtprd. Buildroot BlueZ is
  configured to omit SAP because it collided with RFCOMM channel 8 on the
  working Armbian setup. Radio startup mirrors the verified `/dev/ttyBT0` /
  `hciattach_opi -s 1500000 ... sprd` flow.
- Added the `opi3` Docker Compose build service and Buildroot instructions.
- Buildroot defconfig parsing passed. The complete cross-build passed, including
  the Linux 6.12.20 kernel, AOA patches, UWE5622 modules, `aawgd`, `umtprd`,
  firmware, Orange Pi HCI helper, U-Boot/ATF and final GPT image generation.
- The AOA patch series needed 6.12 compatibility fixes for the HID API and
  duplicate handler symbols. The historical `android_work` workqueue report
  motivated a patch that removes unused configfs USB_STATE worker scheduling;
  this is only a mitigation hypothesis until the Buildroot image is exercised.
- Verified the generated GPT header and partition-array CRCs, FAT boot label,
  rootfs PARTUUID reference, and presence of `sprdwl_ng.ko`,
  `uwe5622_bsp_sdio.ko`, and `sprdbt_tty.ko`. The generated image is
  `images/sdcard-orangepizero3.img` (320.9 MiB), SHA-256
  `3a90fb95e98aa14e48d85fbd0ab8810c7900800476369949bd5fb399cd5a343f`.
- The local image contains the user's public SSH key for headless access. Its
  `authorized_keys` file is ignored by Git; the private key is not copied into
  the image or repository.
- No Buildroot image has been written to the microSD or booted on the board.
  Pending hardware tests: boot, SSH, UDC/gadget enumeration, UWE5622 radio and
  Bluetooth, 5 GHz AP, phone pairing, AOA handshake, car operation, reconnection,
  abrupt power removal and filesystem recovery. Armbian success does not
  validate Buildroot runtime behavior.
- Next: install the image on the microSD and boot the board, then validate the
  radio, AOA and vehicle sequence while collecting persistent logs.

## Latest hardware validation (2026-10-25)

- Installed and booted the Armbian `6.18.58` kernel/DTB with MUSB gadget and Android Accessory support. Running kernel: `6.18.58-current-sunxi64`.
- Offline SD recovery enabled `ssh.socket` and removed the network ordering dependency. After the user reinserted and powered the card, SSH root public-key login succeeded at `192.168.15.73`; the override permissions were corrected to `0644` after systemd warned about the raw-image permissions.
- Board diagnostics confirmed `/sys/class/udc/musb-hdrc.4.auto`, ConfigFS, `CONFIG_USB_MUSB_GADGET=y`, `CONFIG_USB_CONFIGFS_UEVENT=y`, and `CONFIG_USB_CONFIGFS_F_ACC=y`. The `/dev/usb_accessory` node exists after accessory configfs setup.
- Real USB data path validated with a temporary CDC ACM gadget: UDC reached `configured`; the Windows host enumerated the device. The gadget was unbound and removed; the UDC returned to `not attached`.
- The installed 5 GHz AP service is advertising `AAWirelessDongle` on channel 36 / 5180 MHz with WPA2 and country `BR`. A read-only Windows Wi-Fi scan saw it at 92% signal. The dedicated DHCP service is active on `10.0.0.1/24`, range `10.0.0.2`–`10.0.0.20`; no phone DHCP lease or sustained throughput test yet.
- Bluetooth HCI `hci0` reports BR/EDR support. With `aawgd` running, BlueZ advertises `WirelessAADongle-8ae3d5` as discoverable and pairable. Phone pairing, SDP exchange and RFCOMM session still need an Android phone.
- A failed user pairing attempt exposed a missing BlueZ agent in the Armbian image. Installed and enabled `aawg-bluetooth-agent.service` (`bt-agent --capability=NoInputNoOutput`) and set BlueZ `DiscoverableTimeout=0`, `PairableTimeout=0`, and `AlwaysPairable=true`. Remote verification: agent registered/defaulted, adapter discoverable and pairable, and the user's `S23 de Lucas` is reported bonded/paired and connected. The phone's pairing UI still needs a retry to confirm user-visible success.
- During Bluetooth service restart, BlueZ logged `RFCOMM server failed for AA Wireless: rfcomm_bind: Address already in use`; the daemon subsequently reported the AA Wireless and HSP profiles active and accepted an HSP HS connection from the phone. The exact scope of the RFCOMM bind warning and Android Auto service discoverability still need phone-side validation; no AA session/AOA was established.
- Follow-up remote inspection while the user's S23 was connected for calls confirmed the warning was repeatable: BlueZ's SAP server reserves RFCOMM channel 8, the same fixed channel used by the upstream AA profile. BlueZ exposes `org.bluez.SimAccess1`, and the kernel RFCOMM debug view showed channel 8 listening while SAP was enabled. Added a BlueZ systemd drop-in to launch `bluetoothd --noplugin=sap`; after applying it remotely, the SAP interface disappeared, BlueZ logged no RFCOMM bind conflict, and channel 8 remained listening for the AA profile. After restarting Bluetooth and the daemon, the phone's paired HSP link reconnected and stayed connected through four 20-second retry intervals. One overlapping initial daemon launch after the Bluetooth restart aborted with an unhelpful `DBus::Error`; systemd's configured retry brought it up cleanly five seconds later. No AA-profile `NewConnection` has occurred, so application RFCOMM traffic and Wi-Fi negotiation still need validation.
- The phone showed the adapter as “connected for calls.” Log inspection exposed an upstream retry bug: `aawgd` tested whether the D-Bus property proxy pointer existed, then disconnected an already-connected HSP link every 20 seconds. Changed this to read `Connected` and skip reconnecting an active device. Rebuilt `aawgd` natively on the Orange Pi; after two retry intervals the phone remained connected and no further HSP disconnect/reconnect was logged. This stabilizes the calls profile but does not establish the AA RFCOMM session.
- Installed and enabled the Orange Pi systemd units. `umtprd`, AP/DHCP, Bluetooth, and gadget preparation are active. The original phone-first (`AAWG_CONNECTION_STRATEGY=1`) setting left both UDC gadget bindings empty while waiting for the phone, so the head unit had no USB device to detect.
- The car test via the Pi USB-C port did not illuminate the Android Auto icon. On the next Ethernet session, the board was reachable, but `aawgd` had no AA-profile RFCOMM `NewConnection`, no phone DHCP lease, and the UDC was unbound; no AOA start request was logged. Changed `/etc/aawgd.conf` on the board and the upstream overlay to `AAWG_CONNECTION_STRATEGY=2` (`USB_FIRST`), then restarted `aawgd`. It now logs `Waiting for the accessory to connect first` and binds the default gadget to `musb-hdrc.4.auto`. The UDC reports `configured` and the kernel emitted `USB_STATE=CONNECTED` / `CONFIGURED` while a USB host was attached, but the host was not identified and this is not counted as a head-unit/AOA test. Bluetooth remains paired and connected for HSP calls; there is still no AA-profile `NewConnection`, phone DHCP lease, or `ACCESSORY=START`. Re-test in the car is required to validate the correction.
- On the next car attempt, the head unit's Android Auto icon appeared, but selecting it showed an error. After Ethernet access returned, the board was running `USB_FIRST`, Bluetooth and AP/DHCP services were active, but the current logs still showed no `ACCESSORY=START`, AA RFCOMM `NewConnection`, or DHCP lease, so the failed projection stage is not identified yet. The phone had been unpaired on its side while BlueZ retained its old bond (`Paired: yes`); removed that stale bond from the Pi. Verified the phone is now absent from BlueZ, adapter `Powered/Discoverable/Pairable=yes`, Bluetooth agent active, and RFCOMM channels 6 and 8 listening. Pair again from the phone and inspect the live journal monitor before another car attempt.
- After removing the stale bond, the S23 paired again successfully. The live journal captured both HSP and AA Wireless RFCOMM `NewConnection`, the complete Wi-Fi setup exchange (`WifiStartRequest`, `WifiInfoRequest`, `WifiInfoResponse`, `WifiStartResponse`, `WifiConnectStatus`), and DHCP lease `10.0.0.7` on `AAWirelessDongle`. This verifies Bluetooth AA control-channel and Wi-Fi AP/DHCP negotiation. The proxy still has no TCP client and there is no `ACCESSORY=START`; in `USB_FIRST` it remains waiting for the car's AOA request. Android Auto projection is not yet working. Retest with the paired phone and car attached while capturing the AOA event and TCP connection.
- User subsequently achieved complete in-car Android Auto sessions (Waze, Spotify, audio). After switching to `PHONE_FIRST` and renaming the AP, every reported car connection/ignition cycle works on the first try. Most recent drive report: music quality remained excellent with no perceived quality loss; one or two very brief music stutters occurred and were not bothersome. An incoming phone call during the drive worked perfectly. The daemon proxy forwards buffers with `read`/`write` and performs no audio decode/transcode. Touch operation, Android Auto voice-input path, abrupt-power-cut, heat, and long endurance remain unconfirmed; the fresh car-run journal has not been reviewed.
- User also reports that after turning the car off normally and starting it again, Android Auto worked on the first try. This is one successful off/on cycle, but the USB port's 5 V hold-up after ignition-off was not measured. Daily power removal remains a reliability item: persistent journal logs are stored on the SD card, and repeated power-cut recovery / filesystem checks have not been run. SSH was unavailable at the latest check, so the current boot and filesystem state could not be inspected remotely.
- Based on the reported race where the head unit exposes its Android Auto button before the phone is ready, switch the connection strategy back to `PHONE_FIRST` (`AAWG_CONNECTION_STRATEGY=1`). In this mode `aawgd` starts its TCP listener and Bluetooth before binding the default USB gadget; it binds USB and waits for AOA only after the phone has joined the AP and connected to TCP. The intended effect is to make the head unit see the dongle only after the phone-side link is ready. This is applied to the board and source config; confirm the startup order and reconnect stability in-car.
- For vehicle testing, the board's AP was customized to `Android_Auto_Peugeot_208`; it was supplied to the phone during Bluetooth Wi-Fi negotiation and auto-joined successfully. The project default has since been restored to the generic `AAWirelessDongle` in the rootfs config, hostapd template, and Armbian helper. This source change does not alter the SSID configured on the already-installed board.
- Installed the modified daemon on the board and verified the latest live cycle over SSH: S23 AA Wireless RFCOMM connected, received `Android_Auto_Peugeot_208` over the Bluetooth Wi-Fi negotiation, associated to the 5 GHz AP, received DHCP `10.0.0.9`, and connected to TCP `5288`. Only after TCP acceptance did the daemon log `USB Manager: Enabled default gadget`, as intended by `PHONE_FIRST`. Since no head-unit AOA request arrived in that observation, the 30-second AOA wait expired and the daemon retried; this is not an in-car validation. The timeout cleanup patch leaves no `CLOSE-WAIT` socket on port 5288 after retries.
- The latest user report confirms the renamed AP, delayed USB exposure, and repeated first-try car reconnection work in their use.
- The Orange Pi has no SSH path in the garage when its Ethernet cable is disconnected; I will not assume live remote observation during the car run. Checked Armbian logging over SSH: `/var/log/journal` persists under `/var/log.hdd/journal` on the SD card, and `journalctl --list-boots` shows records from earlier boots. After the car run, reconnect Ethernet at the PC and collect the preceding boot's `aawgd`, Wi-Fi/DHCP, and kernel journal entries remotely; no manual command is needed at the car.
- Fixed two bring-up issues found during live setup: load `libcomposite` before creating ConfigFS gadgets, and declare foreground `umtprd` as systemd `Type=simple` (with the `/dev/ffs-mtp` mountpoint created first).
- No `BUG: workqueue lockup` or `android_work [libcomposite]` has reappeared in the short current service run. A MUSB `request ... not queued to ep1in` message appeared during gadget teardown. The previous long lockup is not considered fixed; sustained AOA traffic remains untested.
- The user has reported repeated successful Android Auto sessions in the Peugeot, first-try reconnection, a perfect incoming call, and one or two very brief music stutters over the latest drive. AOA host-initiated handshake logs, touch, Android Auto voice-input path, abrupt-power-cut, heat, and endurance still need validation. The historical `android_work [libcomposite]` lockup is unresolved under sustained gadget traffic.

### Kernel lockup investigation (in progress)

- The board's `dmesg` after booting the AOA-capable 6.18.58 kernel repeatedly reports `BUG: workqueue lockup` on the `events` pool, with an in-flight `android_work [libcomposite]` callback. This is a confirmed kernel stall, but the captured output did not include a stack trace, so the precise cause remains unproven.
- Added a follow-up kernel patch to stop scheduling configfs's generic `USB_STATE` uevent worker from Android control requests and disconnect. The project's AOA setup request dispatch, `acc_ctrlrequest_composite()`, and accessory `ACCESSORY=START` handling remain in place. This is a mitigation hypothesis and requires board validation.
- Rebuilt candidate `26.11.0-trunk.110` with the first version of that patch; the source patch applied and kernel compilation started. That build has not completed yet. The local patch was then cleaned to remove an empty post-configuration block; the in-flight build has the behaviorally equivalent version with the empty block.
- Do not treat the candidate as stable or claim that it fixes the lockup until the package is built, installed, and the board is observed under USB/AOA activity for an extended period.
- The candidate build completed successfully in 17:50. The image package reports `26.11.0-trunk.110` / ARM64 and contains `usb_f_accessory.ko` and `musb_hdrc.ko`; its config has `CONFIG_USB_MUSB_GADGET=y`, `CONFIG_USB_CONFIGFS_UEVENT=y`, and `CONFIG_USB_CONFIGFS_F_ACC=y`. Package artifacts are in ignored `port/orangepi-zero3/build/kernel-candidate-lockup-mitigation/`. SHA-256 DTB: `05508d4f26a4a23152e435fbe2af4f7b3bd787b3bf494fbff2d712afdf188a6f`; image: `ea7186309ab2f006a11addd6231093eeb34b1a7acb5740408fa04b6290b99cc1`.

## Investigated

- Cloned `nisargjhaveri/WirelessAndroidAutoDongle` (`main`, initial checkout `ef64522`) and initialized its pinned Buildroot submodule (`3815d578c5759fa824322ea3d95ad51b55ab888e`).
- Read the full upstream README and BUILDING guide; inspected the `aawg` package, USB accessory manager, BlueZ profile registration, TCP forwarder, original network and startup scripts, and Raspberry Pi-only Buildroot defconfigs.
- Confirmed upstream daemon's media/data path is a raw bidirectional TCP-to-`/dev/usb_accessory` byte forwarder. The daemon does not transcode audio/video. It depends on Linux AOA `f_accessory` and configfs rather than implementing AOA in userspace.
- Consulted Orange Pi build and Linux-sunxi board references plus aa-proxy-rs documentation. Those sources do not prove USB gadget/AOA or radio feature support on the specific Zero 3 plus Armbian image.

## Implemented

- Added `port/orangepi-zero3/` Armbian bring-up documentation, a read-only board diagnostic, target-only native ARM64 build and installer scripts, daemon preflight and systemd services.
- Added systemd preparation for the two original configfs gadgets (default/MTP and AOA accessory) and the upstream `umtprd` FunctionFS endpoint. These still require a kernel with `f_accessory` and should be tried only after the diagnostic and simple gadget test.
- Follow-up review found that the FunctionFS systemd unit assumed `/dev/ffs-mtp` existed. The unit now creates this volatile mountpoint on each start before mounting FunctionFS, so a clean boot does not fail solely because `/dev` was recreated.
- Added an Orange Pi AP configuration script plus dedicated systemd AP/DHCP units for `wlan0` on 5 GHz channel 36, with the correct Brazil regulatory country. The installer disables generic Debian hostapd/dnsmasq instances and enables only the dongle-specific services.
- The ConfigFS setup explicitly loads `libcomposite`; the FunctionFS service uses `Type=simple` for foreground `umtprd`; and systemd orders the AP and proxy after the Armbian AW859A Wi-Fi/Bluetooth driver services.
- Left upstream daemon and Raspberry Pi Buildroot configuration unchanged. Armbian service refuses to start if UDC, configfs gadget prerequisites, `/dev/usb_accessory`, BlueZ, or `wlan0` are missing.

## Tested

- Repository clone and pinned Buildroot submodule checkout completed.
- Docker Compose image built. ARM64 `raspberrypi5_defconfig` Buildroot `aawg` and `umtprd` package builds completed. The ignored files in `port/orangepi-zero3/build/` are ELF64 AArch64 PIE binaries. `aawgd` depends on dbus-cxx, sigc++ 3, protobuf-lite 29, and Abseil shared libraries; this was a compiler check, not an Orange Pi image. Buildroot runtime ABI/library compatibility with Armbian is unverified, so use the native Armbian build script for installation.
- Ran POSIX shell syntax validation (`sh -n`) on every new script successfully. `readelf` confirmed ELF64, AArch64, PIE and listed the `aawgd` shared-library dependencies.
- Validated the FunctionFS pre-start directory-creation command syntax and reviewed the resulting unit; actual systemd startup and FunctionFS mount remain pending on Orange Pi hardware.
- Downloaded the Armbian community Debian 13 Trixie minimal image for `orangepizero3` (`26.11.0-trunk.108`, kernel `6.18.57`). The published compressed-image SHA-256 matched (`3d8ef4b125b8b1029a516be9d91e8decb544c3019334626ee22e39ab7ad45015`). Wrote it to the identified 16 GB microSD and verified the entire 1,619,001,344-byte raw image by reading the card back (`a6969da7fab2bb5fe818e4ab90aa2bd28ad3b5c4dbf3dd824abc9d451a899555`). The board booted this image successfully, as confirmed below.
- Commit `7535138` added the initial Armbian port scaffolding. No remote push was made.
- The flashed card booted successfully on the Orange Pi Zero 3. Confirmed remotely: Armbian Debian 13, ARM64, kernel `6.18.57-current-sunxi64`, correct device-tree model, Ethernet, `wlan0`, and active BlueZ/HCI UART controller (Spreadtrum, HCI 5.0). RFCOMM kernel support is loaded. This verifies basic boot/radio enumeration, not phone pairing, SDP, or AA profile operation.
- On-target ARM64 build completed for `umtprd` and `aawgd`; the daemon and runtime `dbus-cxx` library are installed on the board and `ldd` resolves all shared libraries. The first attempt exposed two build defects, fixed locally: the script omitted `PKG_CONFIG=pkg-config`, and the Makefile placed link libraries before objects. The source Makefile now separates compile flags from link libraries and puts `LDLIBS` after objects.
- On-target `iw list` advertises AP mode on both 2.4 GHz and 5 GHz. A temporary WPA2 hostapd test on channel 36 returned `AP-ENABLED` while Bluetooth remained active; the test was stopped and the regulatory setting reset. The development PC's Wi-Fi scan did not show the test SSID, so independent client discovery, DHCP, throughput and coexistence stability remain unverified.
- A temporary ConfigFS CDC ACM gadget bound to `musb-hdrc.4.auto`; Windows enumerated `USB Composite Device` (`VID_1D6B&PID_0104`) and `USB Serial Device (COM5)`. The test gadget was unbound and removed. This confirms the USB-C data path and generic peripheral gadget functionality with this setup.
- The previously installed `6.18.57` kernel lacked `CONFIG_USB_CONFIGFS_F_ACC`; it has been replaced by the verified `6.18.58` kernel described above.
- Confirmed Armbian's `orangepizero3` framework selects Linux `6.18.58` for the current branch and the `uwe5622-allwinner` extension. Staged the upstream AOA patches and enabled `CONFIG_USB_CONFIGFS_UEVENT=y`, `CONFIG_USB_CONFIGFS_F_ACC=y`, and `CONFIG_USB_MUSB_GADGET=y`. Updated the first AOA patch for the 6.18 ConfigFS include layout and HID API. The patches apply and the ARM64 cross-build completes.
- Kernel cross-build attempts exposed case-colliding Linux file paths in the Windows-originated Armbian checkout (`xt_DSCP.h`/`xt_dscp.h`, similar netfilter headers and `.c` files). Restoring the tracked files in the Armbian pre-build step allowed the build past compile errors and through module compilation to `modpost`; `modpost` then reported duplicate exports from `xt_RATEEST`/`xt_rateest`, leading to a broader restore list for all colliding paths.
- After freeing space on `C:`, Docker still had damaged/unavailable containerd blobs. With authorization, Docker Desktop and its WSL backend were restarted to release the busy data disk; the persistent `opi3-armbian-build` volume was readable afterward. No volumes or images were removed. The separate PostgreSQL container restarted and is running again.
- The first recovered kernel build completed but inspection showed `CONFIG_USB_MUSB_GADGET` was off, so its AOA image was rejected as an install candidate. Enabled the MUSB peripheral mode in the Orange Pi kernel staging script and rebuilt. The second build completed successfully in 17:47, kernel `6.18.58-S2926-D68f5-Pc682-C5e8f-H0759-HK01ba-Vc222-Bd5c8-R448a`. Verified the packaged kernel config has `CONFIG_USB_MUSB_GADGET=y`, `CONFIG_USB_CONFIGFS_UEVENT=y`, and `CONFIG_USB_CONFIGFS_F_ACC=y`; the image package contains `usb_f_accessory.ko`, `musb_hdrc.ko`, and `sunxi.ko`. Copied the kernel image and DTB `.deb` files to ignored `port/orangepi-zero3/build/kernel-candidate/`; SHA-256: image `a00e1151d477b91a723561eff8b27d5fddda037dbdfa7ac1051cf66751bc55c3`, DTB `e428824bf66141053f4988c10fd6582136e3f4b5cc49bd40b0c83cf84baff594`. The Orange Pi still boots the original `6.18.57` kernel; no kernel package has been installed.
- Installed hostapd/dnsmasq and the project-specific systemd services. The generic Debian hostapd/dnsmasq units are disabled; the dongle's dedicated services bind only `wlan0`. `aawgd`, `umtprd`, AP and DHCP services are currently active on the board. No Android phone or vehicle head-unit session has been tested.
- Port source changes are committed locally only; no remote Git push was made. The current port service files/config were installed on the Orange Pi over SSH.

## Pending / blockers

- Pair a test Android phone with `WirelessAADongle-8ae3d5`; verify the AA Bluetooth profile, SDP, RFCOMM, Wi-Fi association and actual DHCP lease while retaining the SSH link over Ethernet.
- Capture the normal AOA sequence from the smartphone: default gadget enumeration, host AOA start request, accessory VID/PID enumeration, `/dev/usb_accessory` data path, and byte-forwarded TCP session. The current daemon is idle in phone-first mode; no AOA handshake has occurred.
- Monitor the kernel during repeated AOA attach/detach and extended traffic. The historical `android_work [libcomposite]` workqueue lockup has not recurred during this short run, but was not disproven; investigate any new lockup before vehicle testing.
- Confirm board revision USB-C VBUS/power behavior and test with the head unit without back-feeding the PC. Then validate Android Auto video/audio/touch/microphone, reconnection, abrupt power cut, filesystem health, heat and endurance in the Peugeot.
- DHCP daemon is running, but no lease/client throughput or Wi-Fi/Bluetooth coexistence test has been completed.

## Next recommended task

Have the user test with an Android phone in range. Observe `journalctl -fu aawgd.service`, BlueZ pairing/RFCOMM state, dnsmasq lease logs and UDC state over SSH. Validate the phone-initiated AOA transition before connecting to the Peugeot head unit.

## Offline SSH recovery (2026-10-25)

- After another board reboot, `192.168.15.73` still answered ping but actively refused TCP/22. A scan of the local `/24` found no SSH endpoint matching the Orange Pi; other SSH hosts were unrelated.
- The user inserted the microSD into the PC's USB reader. Windows sees a 15.93 GB removable disk with one Linux partition beginning at 4 MiB. WSL cannot attach this USB reader directly, so a temporary sparse image was made by reading the partition; the card itself was not modified during inspection.
- The persistent filesystem journal was pending recovery. `e2fsck -fy` on the temporary image replayed it and repaired the image; a follow-up `e2fsck -fn` passed.
- Inspection found `ssh.service` enabled and `sshd` installed, with `PermitRootLogin yes`, `PubkeyAuthentication yes`, no `sshd_not_to_be_run` marker, and the current PC's root public key present in `/root/.ssh/authorized_keys`.
- The captured current-boot journal shows DHCP obtaining `192.168.15.73`, reaching `sockets.target`, and starting AW859A Wi-Fi/Bluetooth and `wpa_supplicant`; it contains no `ssh.service` start or `multi-user.target` record. This suggests startup is stalling before the normal SSH service starts; the exact blocker is not yet proven.
- Prepared a recovery on the temporary filesystem image: enabled Debian's packaged `ssh.socket` under `sockets.target.wants` and added `/etc/systemd/system/ssh.service.d/early-ssh.conf` to remove the `network.target` ordering dependency. `e2fsck -fn` passed after these changes.
- Compared the repaired image against the physical card and wrote only seven differing 1 MiB chunks (7 MiB total). Each written chunk was read back and verified; the full 15.77 GB partition scan completed. The image is at `F:\opi3-recovery\rootfs.ext4.img` and should be retained until SSH is verified.
- The user reinserted the card and powered the board. SSH socket activation was verified remotely at `192.168.15.73`; root public-key authentication succeeded. The board reports kernel `6.18.58-current-sunxi64`.
- Hardware inspection on the running board found `musb-hdrc.4.auto` registered at `/sys/class/udc`, ConfigFS mounted, `CONFIG_USB_MUSB_GADGET=y`, and FunctionFS/configfs accessory support in the kernel config. The UDC reports high-speed maximum; no gadget was configured before testing.
- A temporary ConfigFS CDC ACM gadget was bound to the UDC and reached state `configured`, then unbound and removed. The UDC returned to `not attached`, and `/sys/kernel/config/usb_gadget` was empty afterward. This validates a basic gadget bind/unbind on the physical board; it does not validate AOA or Android Auto.
- No `BUG: workqueue lockup` or `android_work [libcomposite]` appeared in `dmesg` during the brief current boot/smoke-test window. The prior lockup is not considered fixed or disproven by this short run.
- Later live validation confirms aawgd BlueZ profile registration and discoverable/pairable state, 5 GHz AP visibility, active DHCP, active FunctionFS/umtprd, and aawgd TCP listener. Phone-level Bluetooth/RFCOMM/DHCP tests, AOA handshake/IDs, reconnect, and Peugeot head-unit/audio/video/microphone tests remain pending.
