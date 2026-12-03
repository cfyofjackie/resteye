# Rest Eye · 休息一下

一个住在 Mac 刘海或菜单栏里的休息提醒。工作久了，它会提醒你看看远处、闭眼小憩，或跟着角色眨眨眼。

## 下载与上手

支持 macOS 13 及以上，适用于 Apple 芯片和 Intel Mac。

1. 在项目的 Releases 页面下载 macOS ZIP，解压后打开 `Rest Eye.app`。
2. 点击菜单栏里的角色图标，可以开始休息、暂停提醒或打开设置。
3. 在设置里选择提醒间隔、休息方式和展示位置。没有刘海也可以用菜单栏。

首版安装包未经过 Apple 公证，首次打开可能出现系统提示。

## 功能

- 定时提醒望远、闭眼或进行组合休息，也可以随时开始。
- 支持自然眨眼提示和离屏休息计时。
- 可选小猫、小金毛和比格，休息结束提示音可以关闭。

## 从源码构建

在装有 Swift 工具链的 Mac 上运行 `swift build -c release`。应用包使用 [Info.plist](Support/RestEye-Info.plist)，现有的时序、角色动作和屏幕状态检查位于 [Tests](Tests/)。

## 网站

`Website/` 是静态网站，从 [首页](Website/index.html) 开始预览。部署时使用 `Website` 作为输出目录。安装 ZIP 通过 GitHub Release 分发，正式上线时将 [下载页](Website/download.html) 的按钮指向新仓库对应的 Release 附件直链。
