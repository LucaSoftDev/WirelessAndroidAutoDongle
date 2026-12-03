################################################################################
# UWE5622 / AW859A out-of-tree Linux modules
################################################################################

UWE5622_VERSION = 5c07ece40fdb6868fc6e013afb24c9fd02a3fb46
UWE5622_SITE = https://github.com/armbian/uwe5622.git
UWE5622_SITE_METHOD = git
UWE5622_LICENSE = GPL-2.0
UWE5622_LICENSE_FILES = README.md
UWE5622_MODULE_SUBDIRS = .
UWE5622_MODULE_MAKE_OPTS = \
	CONFIG_AW_WIFI_DEVICE_UWE5622=y \
	CONFIG_WLAN_UWE5622=m \
	CONFIG_TTY_OVERY_SDIO=m

$(eval $(kernel-module))
$(eval $(generic-package))
