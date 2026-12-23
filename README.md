# Breaks 简体中文版

一款常驻 macOS 菜单栏的番茄钟。点击计时器图标即可开始专注、安排休息，或按项目回顾本周的时间分配。

本项目是 [Gjin Prelvukaj 的 Breaks v1.4.1](https://github.com/GjinPrelvukaj/Breaks/releases/tag/v1.4.1) 的非官方简体中文版本，保留原项目的 [MIT 许可证](LICENSE)。上游发布标签为 v1.4.1，工程内的应用版本号为 1.4.0。

<img src="docs/timer.png" width="320" alt="中文计时面板，默认专注 25 分钟、短休息 5 分钟、长休息 10 分钟">

## 中文版改动

- 翻译首次引导、计时面板、设置、项目管理、统计、通知和休息建议。
- 计时环按当前阶段显示专注、短休息和长休息状态，暂停后显示“继续计时”。
- 日期、每周回顾、日历提示和 Markdown 专注日志采用简体中文格式。
- 内置智能助手使用中文提示词。该功能需要 macOS 26 或更高版本，并依赖本机 Apple 智能模型的可用性。

## 编译与运行

已在 Apple 芯片 Mac 上使用 Xcode 27.3 编译验证。安装完整的 Xcode 后，在终端执行以下命令。

```sh
git clone https://github.com/zhuokaihou/Breaks-zh-Hans.git
cd Breaks-zh-Hans
xcodebuild -project Breaks.xcodeproj -scheme Breaks -configuration Release \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath ./Build \
  ONLY_ACTIVE_ARCH=YES build
open ./Build/Build/Products/Release/Breaks.app
```

也可以用 Xcode 打开 `Breaks.xcodeproj`，选择 Mac 作为运行目标后按 ⌘R。

本项目使用本地签名并保留应用沙箱，未经过 Apple 公证。中文版的应用标识符为 `local.breaks.zhHans`，与原版分开保存设置和专注记录。两个版本的应用文件均名为 `Breaks.app`，如需并存，请先重命名其中一个。

## 快速上手

点击菜单栏中的计时器图标完成引导。默认每次专注 25 分钟，短休息 5 分钟，每完成 4 次专注后长休息 10 分钟。可在“设置 → 通用”中修改时长和循环次数。

| 默认快捷键 | 操作 |
| --- | --- |
| ⌘⌥B | 开始或暂停 |
| ⌘⌥S | 跳过当前阶段 |
| ⌘⌥R | 重置循环 |

在“设置 → 更多 → 数据”中可以将专注日志导出为 Markdown 文件。
