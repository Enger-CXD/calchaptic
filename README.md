# CalcHaptic — iOS 计算器震动反馈插件（dylib / tweak）

给 **iOS 自带计算器（Calculator.app）** 的按键加入震动反馈，兼容 **iOS 15 / 16**，arm64 / arm64e，支持 rootless 与 rootful 越狱。

## 一、实现原理

插件以动态库（dylib）形式注入系统计算器进程，Hook 按钮的触摸/点击事件，触发系统震动：

- 震动主体：`UIImpactFeedbackGenerator`（iOS 10+，轻 / 中 / 重三档），老系统降级为 `AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)`。
- Hook 点（两层，节流去重）：
  1. `CALCButton`（计算器按钮类）`touchesBegan:withEvent:` —— 手指按下即震；
  2. `UIControl sendAction:to:forEvent:` 兜底 —— 类名以 `CALC` 开头的控件触发，兼容内部类名变化。
- 两次震动最小间隔在 `Tweak.xm` 顶部 `CH_MIN_INTERVAL` 可调，防止双震。

## 二、工程结构

```
CalcHapticTweak/
├── Makefile            # Theos 编译配置
├── CalcHaptic.plist    # 注入过滤：仅 com.apple.calculator
├── control             # deb 包元信息
├── Tweak.xm            # Hook 逻辑 + 震动管理器（核心）
└── README.md
```

## 三、编译环境（必须 macOS）

> dylib / deb 是越狱插件，**不能在 Windows 上编译**，也不是 ipa。需要一台 macOS（或 GitHub Actions 的 macOS runner）+ Theos。

1. 安装 Theos：
   ```bash
   export THEOS=~/theos
   git clone --recursive https://github.com/theos/theos.git $THEOS
   ```
2. 下载对应 iOS SDK 放到 `$THEOS/sdks/`（例如 iPhoneOS16.0.sdk）。
3. 编译打包：
   ```bash
   cd CalcHapticTweak
   make package
   ```
   产物在 `packages/` 目录：`com.example.calchaptic_1.0.0_*.deb`，dylib 在 `layout/` 或编译中间目录。

## 四、安装到越狱设备

- **rootless**（Dopamine / palera1n / Taurine 15+ 等）：把 deb 装入 `/var/jb/`，或把 dylib + plist 放到
  `/var/jb/Library/MobileSubstrate/DynamicLibraries/`。
- **rootful**（checkra1n 等）：放到 `/Library/MobileSubstrate/DynamicLibraries/`。
- 注销 / 重启计算器进程后生效，打开系统计算器按按键即可感到震动。

## 五、可调参数（Tweak.xm 顶部）

| 宏 | 含义 | 取值 |
| --- | --- | --- |
| `CH_DEFAULT_ENABLED` | 震动总开关 | `YES` / `NO` |
| `CH_DEFAULT_LEVEL` | 震动强度 | `0` 轻，`1` 中，`2` 重 |
| `CH_MIN_INTERVAL` | 两次震动最小间隔（秒） | 如 `0.12` |

需要可视化开关/档位时，可再接一个 **Preferences 首选项包**（`PreferenceBundles`），在 `CHHapticManager` 里从 `NSUserDefaults` 读取（代码中已留注释入口）。

## 六、如何确认本机计算器的内部类名

不同版本类名可能不同。可用 Flex 3 / Cycript 探查计算器视图层级：

```cy
# Cycript 附加到 Calculator 后
var vc = [UIApplication sharedApplication].keyWindow.rootViewController;
vc.recursiveDescription.toString()
```

若按钮类名不是 `CALCButton`，把 `Tweak.xm` 中 `%hook CALCButton` 改成实际类名即可；`UIControl` 兜底 Hook 已按 `CALC` 前缀匹配，一般无需改动。

## 七、GitHub Actions 自动打包（无需本地 Mac）

`.github/workflows/build.yml` 已配好：推送到 GitHub 后，在 **macOS runner** 上自动拉取 Theos + iOS 16.5 SDK、安装 `make/ldid/xz`、`gmake package`，把 `deb` 和 `libCalcHaptic.dylib` 作为构建产物（Artifacts）上传，下载后装入越狱设备即可。

**仓库结构约定**：仓库根目录就是工程根，即 `Makefile`、`Tweak.xm`、`CalcHaptic.plist`、`control`、`.github/` 直接放在仓库根（不要多套一层 `CalcHapticTweak/` 文件夹）。

**推送命令清单**（在本机 Git 执行）：

```bash
# 1. 在 GitHub 网页新建一个空仓库，例如 calchaptic（不要勾选初始化 README）

# 2. 进入工程目录，初始化并推送
cd CalcHapticTweak
git init
git add .
git commit -m "CalcHaptic 震动插件初版"
git branch -M main
git remote add origin https://github.com/<你的用户名>/calchaptic.git
git push -u origin main
```

**取产物**：推送后仓库 → Actions 标签页 → 跑完的 `Build CalcHaptic tweak` 运行 → 底部 `calchaptic-artifacts` 下载压缩包，内含：
- `packages/*.deb`：越狱安装包；
- `.theos/**/libCalcHaptic.dylib`：编译出的动态库（连同 plist 一起放入动态库目录也可手动加载）。

> 注意：
> - 越狱插件产物是 **deb / dylib**，不是 `.ipa`；ipa 是独立 App 的安装包，二者打包与签名方式不同。
> - 非越狱设备无法注入系统 dylib；系统 App 的修改只能在越狱环境完成。
> - 若要做成不越狱的独立 App，应走 WebView 套壳（独立 ipa），而不是本插件路线。
> - rootful 旧越狱：去掉 `gmake` 命令里的 `THEOS_PACKAGE_SCHEME=rootless`，并注释 Makefile 中同名变量。

## 八、安全与合规说明

本插件仅做按键震动反馈增强，不读取隐私数据、不绕过签名校验、不解锁付费功能。请仅在自己的设备上、遵守当地法律与设备用户协议的前提下使用。
