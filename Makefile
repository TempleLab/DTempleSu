THEOS_PACKAGE_SCHEME = rootless
ARCHS = arm64
TARGET := iphone:clang:latest:14.0

include $(THEOS)/makefiles/common.mk

DAI_VERSION := 1.0.0
DAI_BUILD_TIME := $(shell TZ=Asia/Shanghai date '+%Y-%m-%d')

TWEAK_NAME = DTempleSu

DTempleSu_FILES = Tweak.m \
	Sources/DAIConfig.m \
	Sources/DAIEnvCheck.m \
	Sources/DAIRuntimeLog.m \
	Sources/DAISettingsInjector.m \
	Sources/DAIStatusProbe.m \
	Sources/DAIEasterEgg.m \
	Sources/DAIHostRowIcon.m

DTempleSu_CFLAGS = -fobjc-arc -ISources -DDAI_VERSION='"$(DAI_VERSION)"' -DDAI_BUILD_TIME='"$(DAI_BUILD_TIME)"'
DTempleSu_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore Security
DTempleSu_INSTALL_PATH = /Library/MobileSubstrate/DynamicLibraries

include $(THEOS)/makefiles/tweak.mk
