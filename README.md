# Rest Eye · 休息一下

一个住在 Mac 刘海或菜单栏里的休息提醒。工作久了，它会提醒你看看远处、闭眼小憩，或跟着角色眨眨眼。

## 下载与上手

支持 macOS 13 及以上，适用于 Apple 芯片和 Intel Mac。

1. [下载 macOS DMG](https://github.com/cfyofjackie/resteye/releases/download/v0.2.0/RestEye-0.2.0-macOS.dmg)，打开后将 Rest Eye 拖到「Applications（应用程序）」。
2. 从「应用程序」打开 Rest Eye，点菜单栏里的角色图标，即可查看下次提醒倒计时、暂停提醒或打开设置。
3. 在设置里选择提醒间隔、休息方式和展示位置。没有刘海也可以用菜单栏。

当前版本未经 Apple 公证。若首次打开被拦截，确认下载自本项目后，可在「系统设置」→「隐私与安全性」点按「仍要打开」。[Apple 官方说明](https://support.apple.com/zh-cn/102445)

需要 ZIP 格式或想查看版本说明，可以前往 [GitHub Releases](https://github.com/cfyofjackie/resteye/releases/latest)。

## 功能

- 定时提醒望远、闭眼或进行组合休息；支持自然眨眼提示、全屏使用策略与离屏休息计时。
- 可选小猫、小金毛和比格；刘海日常展开呈现大号陪伴角色，支持瞳孔跟随、轮换文案与随时间变换天色的风景窗，并可在设置中按需开启刘海休息快捷按钮。
- 设置页提供纯黑白与 macOS 26 原生液态玻璃双外观，以及竖向磁吸滚轮（支持 5 分钟精细刻度与触控板震动）和原生下拉两种调节方式。

## 从源码构建

在装有 Swift 工具链的 Mac 上运行 `swift build -c release`。应用包使用 [Info.plist](Support/RestEye-Info.plist)，现有的时序、角色动作、瞳孔跟随和屏幕状态检查位于 [Tests](Tests/)。

开发协作、分支选择及新会话交接见 [开发交接](docs/HANDOFF.md)。

## 网站

官网筹备中。可以在浏览器里打开本地的 `Website/index.html`，预览产品介绍并体验刘海互动。
