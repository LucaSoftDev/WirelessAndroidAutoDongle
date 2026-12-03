################################################################################
# UWE5622 / AW859A firmware and board Wi-Fi calibration data
################################################################################

UWE5622_FIRMWARE_VERSION = 85521a44f05d300b70f1e48e3dbda3c03f0a4231
UWE5622_FIRMWARE_SITE = https://github.com/armbian/firmware.git
UWE5622_FIRMWARE_SITE_METHOD = git
UWE5622_FIRMWARE_LICENSE = Proprietary
UWE5622_FIRMWARE_LICENSE_FILES = README.md

define UWE5622_FIRMWARE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0644 $(@D)/uwe5622/wcnmodem.bin $(TARGET_DIR)/lib/firmware/uwe5622/wcnmodem.bin
	$(INSTALL) -D -m 0644 $(@D)/uwe5622/wcnmodem-38222.bin $(TARGET_DIR)/lib/firmware/uwe5622/wcnmodem-38222.bin
	$(INSTALL) -D -m 0644 $(@D)/uwe5622/wifi_2355b001_1ant.ini $(TARGET_DIR)/lib/firmware/uwe5622/wifi_2355b001_1ant.ini
endef

$(eval $(generic-package))
