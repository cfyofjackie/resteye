# Rest Eye 会话交接

## 当前发布

- [GitHub 仓库](https://github.com/cfyofjackie/resteye) 的默认分支是 `main`。日常更新从当前主线开任务分支。
- [v0.1.0](https://github.com/cfyofjackie/resteye/releases/tag/v0.1.0) 指向 `2aa46c5`，安装附件有 DMG 和 ZIP。已验证匿名下载及 DMG 文件一致性。
- 官网暂缓上线。若下一轮接着做官网，从公开主线开单独的 `feat/website` 分支。
- 刘海快捷按钮开关的旧试验在原开发仓库的 `feat/notch-shortcuts`。它可供讨论和移植时参考，目前还没有进入公开主线。

## Orca 新会话

| 要做什么 | 如何选分支 |
| --- | --- |
| 讨论方向或审阅其他分支 | 从 `main` 开会话，告诉 Agent 要看的分支和问题。Agent 可以只读比对，无需切换当前工作区。 |
| 实现新功能或修复 | 以 `main` 为基线，为这次任务建自己的 `feat/…` 或 `fix/…` 分支。 |
| 延续已开始的修改 | 选原任务分支。有未提交改动时回到原会话或对应工作区。 |
| 同一会话临时做另一项任务 | 让 Agent 在独立 worktree 建新分支，或在 Orca 开对应分支的新会话。 |

这句话可以直接贴到新的讨论会话里：

> 先读 AGENTS.md 和 docs/HANDOFF.md。这一轮只讨论。请对比分支里的相关改动，给出下一步实现建议。

## 最近交接

### `cfyofjackie/settings-ui`（菜单栏弹窗与设置页 UI 优化）

- **工作区**：`/Users/jeffrey/orca/workspaces/rest-eye-public/settings-ui`
- **代码提交**（**均仅本地提交，未推送远程、未合并到 `main`**）：
  - `9785b5e`：`Refine menu bar popover and two-tab settings UI`（初版极简菜单栏与双标签页设置页）
  - `ba09833`：`Polish settings UI with vertical magnetic wheel, monochrome and Liquid Glass themes`（最终验收版 UI 迭代）
- **改动范围**：
  - [main.swift](../Sources/RestEye/main.swift)：
    - 极简菜单栏弹窗：`暂停提醒`（+ 全屏时动态显示的 `本次全屏暂停提醒`）与 `打开设置…` 归为一组，分隔线下方单独放 `退出` 防误触；支持纯黑白与 macOS 26 原生 Liquid Glass 两种表面，修复未悬停行的玻璃残影。
    - 按用户要求移除「休息结束时轻声提示」功能（`endSoundEnabled`、`restEndSound`）与对应 UI。
    - `ReminderModel` 持久化放宽 `interval` 校验到 `10～60` 分钟每 `5` 分钟一档；设置窗口启用透明标题栏 + `fullSizeContentView`（`548 × 615`）。
  - [RestSettingsView.swift](../Sources/RestEye/RestSettingsView.swift)：
    - 弃用基于 `NSTableView` 的 `Form(.grouped)`，改用轻量纯 SwiftUI 分组卡片与独立倒计时头，消除顶部双标签切换滞后感。
    - 保留「纯黑白」与 Apple 原生「液态玻璃」（`#available(macOS 26.0, *)` `NSGlassEffectView` / `.glassEffect` / `.buttonStyle(.glass)`，旧系统优雅回退）双外观切换，并修复液态玻璃顶部标签选中态遮字问题。
    - 保留「磁吸滚轮」与「原生下拉」（AppKit `NSMenu`，去蓝箭头）双交互切换：入口胶囊固定 `100pt` 宽度并改用迷你滚轮刻度线指示符；磁吸滚轮采用收窄的竖向弹出滚筒（`112–116pt`、无底部文字栏），支持双指上下滑/拖动/点选及 MacBook Force Touch 触控板原生 `.alignment` 震动反馈；「提醒间隔」主刻度标 `10/20/30/45/60`，中间 `15/25/35/40/50/55` 隐藏短刻度可磁吸卡位。
    - 「离屏长休息」拆为上下两行对齐；「角色样式」固定行高防止切换角色时上下跳动；保留「菜单栏小猫动作」，移除「试一下」测试卡片。
  - 未改动核心计时引擎、提醒规则与屏幕监听逻辑，未覆盖或重启正式版 `Rest Eye.app`。
- **验证结果**：
  - **编译与自动检查**：`swift build`（Debug）、`swift build -c release`（Release）均零警告通过；`python3 Tests/check-screen-availability.py`、`ExtendedRestChecks`、`MascotMotionChecks` 全部 `PASS`。
  - **实际安装启动**：已打包并 ad-hoc 签名独立隔离测试包 `TestBuilds/Rest Eye Beta.app`（`local.rest-eye.beta`，`.gitignore` 已忽略），冒烟启动无 `stderr` 报错，且经用户双击实机运行验证。
  - **用户体验验收**：用户已完成本阶段实机验收并认可当前 UI 效果。
- **待验收项与下一步**：
  1. 当前分支已本地提交，暂不合并到 `main`、暂不推送远程。
  2. 待后续功能梳理（如「离屏长休息」「记得眨眨眼」去留、滚轮参考图视觉精修，以及是否将顶部临时外观/交互切换开关整理进正式设置项）完成后，再继续迭代或按授权合并发布。
