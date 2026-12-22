ARCHS = arm64 arm64e
TARGET = iphone:clang:16.5:16.0
INSTALL_TARGET_PROCESSES = sharingd Preferences SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = AirDropEveryoneAlways
AirDropEveryoneAlways_FILES = Tweak.x
AirDropEveryoneAlways_CFLAGS = -fobjc-arc

# Debug log: /var/mobile/tmp/AirDropEveryoneAlways-<process>.log
ifeq ($(AIRDROPEVERYONEALWAYS_DEBUG),1)
AirDropEveryoneAlways_CFLAGS += -DAIRDROPEVERYONEALWAYS_DEBUG=1
endif

include $(THEOS_MAKE_PATH)/tweak.mk
