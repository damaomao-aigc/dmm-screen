# 大猫猫截屏

<img src="assets/DamaomaoLogo.png" alt="大猫猫截屏 Logo" width="128">

一个只做“框选截图 → 复制到剪贴板”的 macOS 菜单栏工具。

图标参照大猫猫 VI V1.2 的产品家族视觉制作，并已获项目方确认用于本公开项目；使用范围和文件校验值见 [标志台账](assets/brand-approval.json)。

## 使用

1. 从 [Releases](https://github.com/damaomao-aigc/dmm-screen/releases) 下载 DMG，打开后将“大猫猫截屏.app”拖到“Applications”，再打开应用。菜单栏会出现大猫猫图标。也可以运行 `./build.sh` 从源码构建。
2. 按 **Win+2**（Mac 键盘按 **⌘+2**），拖动框选区域。松开鼠标后图片进入剪贴板。
3. 在聊天输入框按 **Win+V**（Mac 键盘按 **⌘+V**）粘贴图片。Windows 键盘的 Win 键在 Mac 上通常对应 Command。

也可点菜单栏的大猫猫图标 → “截屏并复制”。按 Esc 取消截图。截图只放在剪贴板，不自动上传或保存文件。

首次打开若 macOS 要求“屏幕录制”权限，请在“系统设置 → 隐私与安全性 → 屏幕与系统音频录制”中允许该应用，再重新打开。若 macOS 阻止打开自行构建的应用，可在访达中右键点击应用，选择“打开”。

发布包使用本地临时签名，尚未经过 Apple 公证。首次打开下载的应用时，macOS 可能要求你在“系统设置 → 隐私与安全性”中允许打开。

## Mac App Store 版

`DamaomaoScreenshotStore.xcodeproj` 是采用 App Sandbox 和 ScreenCaptureKit 的商店版工程，支持 macOS 15.2 及更新版本。它与上面的 DMG 构建脚本独立。上架资料草稿见 [store/APP_STORE.md](store/APP_STORE.md)，隐私说明见 [PRIVACY.md](PRIVACY.md)。

打开 Xcode 工程，选择 `DamaomaoScreenshot` scheme，在 Signing & Capabilities 中选择自己的开发者团队后归档并分发至 App Store Connect。`project.yml` 是可选的 XcodeGen 工程配置；修改它后运行 `xcodegen generate` 同步工程。

## 从源码构建

需要 macOS 12 或更新版本及 Xcode 命令行工具。在项目目录执行 `./build.sh`，会生成支持 Apple 芯片和 Intel 芯片的 `大猫猫截屏.app`。

执行 `./package-dmg.sh` 会重新构建应用，并在 `dist/` 中生成 DMG 安装包。
