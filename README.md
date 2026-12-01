# CalcVibe — iOS 计算器按键震动反馈插件（dylib / tweak）

给 iOS 自带计算器（`com.apple.calculator`）的按键加入触感震动反馈，右上角悬浮齿轮按钮可开关震动、调节弱 / 中 / 强三档，设置通过 NSUserDefaults 持久化。

## 一、功能

- Hook 控件点击事件，按键时触发 `UIImpactFeedbackGenerator` 震动；
- 悬浮齿轮 ⚙️ 按钮打开设置面板：总开关 + 强度分段（弱 / 中 / 强）；
- 面板打开期间屏蔽背景按键震动；
- 仅注入计算器进程（`Filter.plist` 限定 `com.apple.calculator`），不影响其他 App。

## 二、工程结构

```
calchaptic/
├── Makefile              # Theos 编译配置（arm64 / arm64e，iOS 15.0+，rootless）
├── control               # deb 包元数据
├── Tweak.xm              # 插件源码（Logos / Objective-C）
├── CalcVibe.plist        # 注入过滤：仅 com.apple.calculator
└── .github/
    └── workflows/
        └── build.yml     # GitHub Actions：macOS 自动编译并上传 dylib / deb
```

## 三、GitHub Actions 自动编译（无需本地 Mac）

1. 推送到 main 分支后自动触发；也可在仓库 **Actions** 页面手动 **Run workflow**。
2. 跑完后进入对应运行，底部 **Artifacts** 下载 `calcvibe-artifacts`，内含：
   - `packages/*.deb`：越狱安装包；
   - `.theos/**/libCalcVibe.dylib`：编译出的动态库（连同 plist 一起放入动态库目录也可手动加载）。

> 之前一次运行失败是 macOS runner 排队未抢到机器（`job was not acquired by Runner` / 容量紧张），并非代码编译错误；重跑即可。

## 四、安装到越狱设备

- **rootless**（Dopamine / palera1n / Taurine 15+ 等）：装入 `/var/jb/`，或把 dylib + plist 放到 `/var/jb/Library/MobileSubstrate/DynamicLibraries/`。
- **rootful**（checkra1n 等）：放到 `/Library/MobileSubstrate/DynamicLibraries/`，并去掉 Makefile / workflow 里的 `THEOS_PACKAGE_SCHEME=rootless`。
- 注销或重启计算器进程后生效。

## 五、说明与合规

本插件仅做按键震动反馈增强，不读取隐私数据、不绕过签名校验、不解锁付费功能。请仅在本人自有设备上、遵守当地法律与设备用户协议的前提下使用。产物是 deb / dylib，不是 .ipa；非越狱设备无法注入系统 dylib。
