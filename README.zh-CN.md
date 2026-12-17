# Taplet

[![Release](https://img.shields.io/github/v/release/fxph35/Taplet)](https://github.com/fxph35/Taplet/releases/latest)
[![CI](https://github.com/fxph35/Taplet/actions/workflows/ci.yml/badge.svg)](https://github.com/fxph35/Taplet/actions/workflows/ci.yml)
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-000000?logo=apple&logoColor=white)
![Universal](https://img.shields.io/badge/Arch-Apple%20Silicon%20%26%20Intel-orange)
![Swift](https://img.shields.io/badge/Swift-SwiftUI%20%2B%20AppKit-F05138?logo=swift&logoColor=white)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

[English](README.md) · **简体中文**

**双击一个键，打开应用、发送快捷键，或直接调用应用里的某个功能。**

Taplet 是一款轻量（约 1.5 MB）、零第三方依赖的原生 macOS 菜单栏工具，使用 SwiftUI 与 AppKit 编写，纯本地运行无网络请求。你可以双击左边的 <kbd>⌘</kbd> 打开 App Store 的「更新」页面，双击右边的 <kbd>⌘</kbd> 打开 Safari。平时照常用 <kbd>⌘</kbd> + <kbd>C</kbd> 复制，Taplet 会忽略这次组合键操作。

![Taplet 界面预览。左图为左右 Command 共用一个动作，右图为左键打开 Safari、右键发送快捷键。](.github/assets/Taplet-zh.png)

## 一个键，一个动作

选择 <kbd>⌘ Command</kbd>、<kbd>⌥ Option</kbd>、<kbd>⌃ Control</kbd> 或 <kbd>⇧ Shift</kbd>，再决定左右两侧如何使用。

- **左右共用**　双击任意一侧，都执行同一个动作。两次要按同一侧。
- **分开设置**　左右各绑定一个动作。只用右侧时，左侧留空即可。要移除已有动作，点开动作类型菜单，选择「清除绑定」。

Control 只设一个动作。Command、Option 和 Shift 都分开设置时，最多可以配置 **7 个独立手势**。每次双击只执行一个动作。

| 双击手势 | 动作类型 | 示例设置 | 效果 |
| --- | --- | --- | --- |
| 左 ⌘ | URL Scheme | `macappstore://showUpdatesPage` | 打开 App Store 的「更新」页面 |
| 右 ⌘ | 应用 | Safari | 打开或切换到 Safari |
| 任一侧 ⌥ | 快捷键 | <kbd>⌘</kbd> + <kbd>⇧</kbd> + <kbd>5</kbd> | 调出 macOS 截屏工具栏 |

## 安装

需要 macOS 13 及以上版本（Apple Silicon 与 Intel 通用）。

### 使用 Homebrew（推荐）

```sh
brew tap fxph35/taplet https://github.com/fxph35/Taplet
brew install --cask fxph35/taplet/taplet
```

安装时会自动清除 macOS 隔离标记，无需手动解除限制。后续升级执行 `brew upgrade --cask taplet` 即可。

### 手动下载

在 [Releases](https://github.com/fxph35/Taplet/releases) 页面下载最新的 `.dmg` 安装包，打开后将 **Taplet.app** 拖入「应用程序」文件夹即可。由于浏览器下载的预编译包采用本地 ad-hoc 签名（未经 Apple Developer ID 公证），首次打开若提示「已损坏」或「无法验证开发者」，可在终端执行：

```sh
xattr -cr /Applications/Taplet.app
```

## 从源码运行

用 Xcode 打开 [Taplet.xcodeproj](Taplet.xcodeproj)，选择 **Taplet → My Mac**，按 **⌘R** 运行。

也可以安装 Xcode 或 Xcode Command Line Tools，在项目根目录运行以下命令。

```sh
bash build.sh
```

脚本使用本机架构编译并在当前目录生成 `Taplet.app`。建议把它移到「应用程序」文件夹，再双击启动。临时试用也可以在当前目录运行 `open ./Taplet.app`。如需打包通用架构 `.dmg` 或运行全部测试：

```sh
bash dmg.sh        # 打包通用架构（arm64 + x86_64）DMG
bash Tests/run.sh  # 运行全部单元测试、事件、引导与多语言测试
```

首次启动时，Taplet 会尝试注册为登录项。点击右上角的齿轮，可统一设置登录自启、菜单栏图标、语言、双击间隔和辅助功能。隐藏图标后，从访达或聚焦搜索重新打开 Taplet 即可返回设置。

## 第一次使用

1. 点击菜单栏的 **Taplet** 图标，按提示在「系统设置 → 隐私与安全性 → 辅助功能」中允许 Taplet。全局双击识别和发送快捷键需要这项权限。把引导卡片中的 Taplet 拖到辅助功能列表并打开开关。若已在列表中，直接打开开关即可。也可点击「＋」添加。
2. 选择 **Command → 左右共用**，将动作设为「URL Scheme」，输入 `macappstore://showUpdatesPage`。这个地址会打开 App Store 的「更新」页面。
3. 点击动作旁的 **▶** 试运行。这个按钮会实际执行动作。
4. 关闭面板，快速按下并松开同一侧的 <kbd>⌘</kbd> 两次。

选择「快捷键」后，直接按下要发送的组合键，按 <kbd>Esc</kbd> 取消录制。快捷键会交给当前应用或系统处理。

输入地址后，Taplet 会显示 macOS 为该链接选择的应用名称和图标，编辑时不会打开链接。

## 双击没反应？

- **试运行有效，双击无效**　检查面板顶部是否显示「已开启」，确认辅助功能权限和左右键设置。双击间隔默认为 325 毫秒，可在右上角调整到 200–600 毫秒。
- **URL 打不开**　确认对应应用已安装并支持该地址。打开应用本身可以直接选择「应用」。
- **两个工具同时响应**　关闭另一个工具的同名手势，或在 Taplet 中改用另一侧的键。

## 权限与数据

Taplet 在本机判断两次按键是否构成双击。检测到普通按键、鼠标点击或滚动时，会取消本次识别。绑定、双击间隔和语言设置保存在本机的 `UserDefaults` 中。打开 URL 时，完整地址会交给对应应用处理，请避免把密码或令牌写进绑定地址。

## 添加语言

在 Xcode 项目的 Localizations 中新增语言，勾选 `Localizable.strings` 和 `InfoPlist.strings`，将文件放在 [Taplet/Languages](Taplet/Languages) 下对应的目录，例如 `ja.lproj`。翻译等号右侧的文案，保留键名和 `%@` 占位符。`language.name` 填写该语言的自称，例如「日本語」。

命令行构建会复制所有 `.lproj` 目录。Taplet 自动列出已打包的语言，缺失的文案回退到英文。运行 `bash Tests/Localization/test.sh` 可检查键名、占位符和旧版语言偏好的兼容性。

## 参与贡献

欢迎通过 Issue 分享使用场景或反馈问题。报告误触或漏触时，请附上 macOS 版本、键盘型号、按键左右侧、双击间隔，以及可以复现问题的按键顺序。提交截图前请遮住私人路径和 URL 参数。

## 开源协议

基于 [MIT](LICENSE) 协议开源。
