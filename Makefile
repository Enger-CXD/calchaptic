# ---------------------------------------------------------------
#  CalcVibe Makefile（Theos）
#  目标：iOS 15 / 16，arm64 / arm64e
# ---------------------------------------------------------------

# 最低部署版本 / SDK 版本（sdks 仓库提供 iPhoneOS16.5.sdk）
TARGET = iphone:clang:16.5:15.0

# 架构（Linux CI 工具链不支持新 ABI arm64e，仅编 arm64；现代 rootless 设备可加载）
ARCHS = arm64

# 越狱方案：rootless（Dopamine / palera1n / Taurine 15+ 等）默认打开；
# 若为 rootful 旧方案（checkra1n 等），注释掉下一行。
THEOS_PACKAGE_SCHEME = rootless

# 注入进程名（仅用于 make 调试附加，实际过滤由 plist 决定）
INSTALL_TARGET_PROCESSES = Calculator

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = CalcVibe

CalcVibe_FILES = Tweak.xm
CalcVibe_FRAMEWORKS = UIKit
# 不把废弃 API 声明警告升级为错误（兼容新 SDK 下的旧 API 调用）
CalcVibe_CFLAGS = -Wno-deprecated-declarations

include $(THEOS)/makefiles/tweak.mk
