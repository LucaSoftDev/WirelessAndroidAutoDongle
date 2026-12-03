################################################################################
# Orange Pi vendor Bluetooth HCI attach binary (arm64)
################################################################################

OPI_HCIATTACH_VERSION = 7f24222b928eab94780f2af03289ce527e07241e
OPI_HCIATTACH_SITE = https://github.com/orangepi-xunlong/orangepi-build.git
OPI_HCIATTACH_SITE_METHOD = git
OPI_HCIATTACH_LICENSE = Proprietary
OPI_HCIATTACH_SOURCE_PATH = external/packages/blobs/bt/hciattach/hciattach_opi_arm64

define OPI_HCIATTACH_BUILD_CMDS
	@test -x $(@D)/$(OPI_HCIATTACH_SOURCE_PATH) || chmod +x $(@D)/$(OPI_HCIATTACH_SOURCE_PATH)
endef

define OPI_HCIATTACH_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/$(OPI_HCIATTACH_SOURCE_PATH) $(TARGET_DIR)/usr/bin/hciattach_opi
endef

$(eval $(generic-package))
