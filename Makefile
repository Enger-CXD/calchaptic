# ---------------------------------------------------------------
#  CalcHapticTweak Makefile（Theos）
#  目标：iOS 15 / 16，arm64 / arm64e
# ---------------------------------------------------------------

# 最低部署版本 / SDK 版本（sdks 仓库提供的是 iPhoneOS16.5.sdk）
TARGET = iphone:clang:16.5:15.0

# 架构
ARCHS = arm64 arm64e

# 越狱方案：rootless（Dopamine / palera1n / Taurine 15+ 等）默认打开；
# 若为 rootless 旧方案（checkra1n 等），注释掉下一行。
THEOS_PACKAGE_SCHEME = rootless

# 注入进程名（仅用于 make 调试时附加，实际过滤由 plist 决定）
INSTALL_TARGET_PROCESSES = Calculator

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = CalcHaptic

CalcHaptic_FILES = Tweak.xm
CalcHaptic_FRAMEWORKS = UIKit AudioToolbox
# 不依赖私有框架；如后续需要读取系统设置可再补 SpringBoardUIServices

include $(THEOS)/makefiles/tweak.mk
