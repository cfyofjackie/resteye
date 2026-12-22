# Rest Eye 会话交接

## 当前发布

- [GitHub 仓库](https://github.com/cfyofjackie/resteye) 的默认分支是 `main`。日常更新从当前主线开任务分支。
- [v0.3.2](https://github.com/cfyofjackie/resteye/releases/tag/v0.3.2)：将设置页、刘海右键与菜单栏的「倒计时状态」与「暂停/恢复开关」彻底合二为一（零多余按钮，运行中点倒计时选暂停时长，暂停中点倒计时一键恢复），并修复原生状态栏菜单关闭时的点击竞态；安装附件为通用架构（Apple 芯片 + Intel）定制安装窗 DMG（`RestEye-0.3.2-macOS.dmg`）和 ZIP（`RestEye-0.3.2-macOS.zip`）。
- 历史版本：[v0.3.1](https://github.com/cfyofjackie/resteye/releases/tag/v0.3.1)（`af55b42`）、[v0.3.0](https://github.com/cfyofjackie/resteye/releases/tag/v0.3.0)、[v0.2.1](https://github.com/cfyofjackie/resteye/releases/tag/v0.2.1)（`ad2c3a7`）、[v0.2.0](https://github.com/cfyofjackie/resteye/releases/tag/v0.2.0)（`854f738`）、[v0.1.0](https://github.com/cfyofjackie/resteye/releases/tag/v0.1.0)（`2aa46c5`）。
- 官网暂缓上线。若下一轮接着做官网，从公开主线开单独的 `feat/website` 分支。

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

### `fix/resume-paused-reminder`（倒计时与暂停/恢复开关合一 + 修复原生菜单关闭竞态，已发布 `v0.3.2`）

- **工作区**：`/Users/jeffrey/orca/workspaces/rest-eye-public/feat-some-new-features`（基于 `main` `41ab4f4`，**已快进合并到 `main`、已推送远程 `origin/main` 并发布 GitHub Release `v0.3.2`**）。
- **代码提交**：`3531b47`、`6f8c1e1`、`0ee6731` 及 `v0.3.2` 版本提交。
- **改动要点**：
  - [RestSettingsView.swift](../Sources/RestEye/RestSettingsView.swift)：去掉额外按钮，将设置页头部状态行升级为可点击状态胶囊——运行中点击弹出 30 分钟 / 1 小时 / 直到手动恢复菜单；暂停中悬停提示「点击继续提醒」，直接点击立即恢复。
  - [NotchExperiment.swift](../Sources/RestEye/NotchExperiment.swift)、[main.swift](../Sources/RestEye/main.swift)、[ReminderModel.swift](../Sources/RestEye/ReminderModel.swift)：刘海右键菜单、菜单栏原生液态玻璃菜单及纯黑白弹窗均改为方案一合一交互（运行中倒计时行本身带 `>` 原生子菜单可选暂停时长；暂停中同一位置变为可点击的 `▶️ 继续提醒 · 剩 MM:SS`，一点即恢复），同时延迟清理 `statusItem.menu` 避免 AppKit 关闭竞态。
- **验证结果**：
  - **编译与自动检查**：`swift build -c release` 零警告通过；`Tests/check-screen-availability.py` 与 `PauseAndUpdateChecks` 全部 `PASS`。
  - **实际安装启动**：已构建并临时签名独立测试包 `TestBuilds/resume-paused-preview/Rest Eye Test.app`（Bundle ID：`local.rest-eye.resume-paused-test`，与正式版偏好隔离）。
  - **用户体验验收**：用户已在独立测试包实机验收通过三端合一交互，已按授权合并到本地 `main`。
- **下一步**：可按需推送 `origin/main` 或随下一个小版本一起发布。

### `cfyofjackie/feat/some-new-features`（多档位暂停原生子菜单 + 应用内 `Restart to Update` + 原生液态玻璃菜单，已发布 `v0.3.1`）

- **工作区**：`/Users/jeffrey/orca/workspaces/rest-eye-public/feat-some-new-features`（基于 `main` `ec9f8af`，**已快进合并到 `main`、已推送远程 `origin/main` 并发布 GitHub Release `v0.3.1`**）。
- **代码提交**：`161f3c2`、`af55b42`（版本标签 `v0.3.1` 指向 `af55b42`）。
- **改动要点**：
  - [ROADMAP.md](./ROADMAP.md)：沉淀完整分期功能规划（含 Onboarding 自主微动效、陪伴角色页微动效、外接显示器与隐藏菜单栏图标冲突的边界策略、下载次数统计、设置页折叠开关等）。
  - [ReminderModel.swift](../Sources/RestEye/ReminderModel.swift)：新增 `PauseDuration`（`暂停 30 分钟` / `暂停 1 小时` / `直到手动恢复`）、单调时钟自动恢复与 `已暂停 · MM:SS 后恢复` 状态文案。
  - [NotchExperiment.swift](../Sources/RestEye/NotchExperiment.swift) & [main.swift](../Sources/RestEye/main.swift)：刘海右键菜单保持简洁状态头，并将「暂停提醒」升级为苹果原生 `NSMenu` 子菜单（`暂停 30 分钟` / `暂停 1 小时` / `直到手动恢复`）；「液态玻璃」模式下点击菜单栏图标改用苹果原生 `NSMenu`（顶部通过透明底 `NativeStatusMenuHeaderView` 保留小猫头像与实时倒计时，下方带原生「暂停提醒 >」子菜单），与 macOS 26 原生液态玻璃完全统一；「纯黑白」模式继续保留极简纯黑白弹窗。
  - [AppUpdater.swift](../Sources/RestEye/AppUpdater.swift)、[MascotStage.swift](../Sources/RestEye/MascotStage.swift)、[RestSettingsView.swift](../Sources/RestEye/RestSettingsView.swift)：实现 GitHub Releases 自动版本检查、刘海小动物探头更新提醒、后台下载 `.zip` 校验并一键「重启以更新」（支持 `--simulate-update` 本地模拟演示；只读卷自动降级为打开下载页）、设置页顶部更新提示横幅与「软件更新」卡片。
  - [PauseAndUpdateChecks.swift](../Tests/PauseAndUpdateChecks.swift)：新增定时暂停、自动恢复、提前恢复、无限期暂停与 `SemanticVersion` 比对检查。
  - [RestEye-Info.plist](../Support/RestEye-Info.plist)、[README.md](../README.md)、[README_ZH.md](../README_ZH.md)：版本升级至 `0.3.1`（Build `301`），更新双语 README 下载链接。
- **验证结果**：
  - **编译与自动检查**：通用架构 `swift build -c release --arch arm64 --arch x86_64` 通过（`file` 校验包含 `x86_64` + `arm64`）；`Tests/check-screen-availability.py`、`ExtendedRestChecks`、`MascotMotionChecks`、`NotchGazeMotionChecks`、`PauseAndUpdateChecks` 全部 `PASS`。
  - **实际安装启动与分发包**：已构建并 ad-hoc 签名 `Releases/v0.3.1/Rest Eye.app`、`RestEye-0.3.1-macOS.dmg`（SHA-256 `47a34fc9…`，复用定制安装窗布局）与 `RestEye-0.3.1-macOS.zip`（SHA-256 `2b1b8214…`）。
  - **用户体验验收**：用户已在隔离测试包实机验收通过刘海小动物更新报信、原生「暂停提醒 >」子菜单与菜单栏原生液态玻璃菜单。
- **下一步**：后续可按 [ROADMAP.md](./ROADMAP.md) 从最新 `main` 逐期开启新分支推进（如 Onboarding 与角色微动效、外接显示器自动切换、下载量统计、设置页折叠开关）。

### `cfyofjackie/feat/repo-decoration`（GitHub 仓库首页与中英双语 README 视觉美化）

- **工作区**：`/Users/jeffrey/orca/workspaces/rest-eye-public/feat-repo-decoration`（基于 `main` `d9d1322`，**已快进合并到 `main` 并推送远程 `origin/main`**）。
- **代码提交**：
  - `31fb67a`、`080a6d0`、`b201017`、`b05d6e2`、`006cd01`（最终形态为英文默认 `README.md` + 简体中文 `README_ZH.md` + 4 张 Retina 清晰度圆角 Animated WebP + 4 张圆角设置截图）。
- **改动要点**：
  - [README.md](../README.md)（英文默认页）与 [README_ZH.md](../README_ZH.md)（简体中文页）：顶部支持 `English | 简体中文` 互相切换；居中排版 Hero 头部（标题、Slogan、Release/Downloads 等 Shields.io 徽章、快捷导航）；无边框 2×2 自动播放圆角 Animated WebP 动态演示；紧跟前置的 Install/下载与安装区；无边框 3 列并排三标签页设置截图 + 居中磁吸滚轮特写 + 精炼特性要点；独立 Privacy/隐私说明小节与 `Back to top` 返回；未公证首次打开说明使用 GitHub `> [!NOTE]` 提示框，源码构建区使用 `<details>` 折叠。
  - GitHub 仓库已配置 About 简介、8 个 Topics 标签（`macos`/`swift`/`swiftui`/`notch`/`menubar`/`eye-care`/`pomodoro`/`indie-app`）及 `1280×640` Social Preview 分享封面图（生成稿保留在 `.gitignore` 的 `References/processed/social-preview-1280x640.png`）；仓库根目录保持标准 MIT [LICENSE](../LICENSE)，新增 [COPYRIGHT.md](../COPYRIGHT.md)、[Sources/RestEye/Resources/Mascots/COPYRIGHT.md](../Sources/RestEye/Resources/Mascots/COPYRIGHT.md) 与双语 `.github/ISSUE_TEMPLATE/`；中英双语 README 末尾新增 `License & Usage` / `协议与使用说明`（核心代码 MIT、17 张 PNG 与 3 只原生绘制角色及品牌保留所有权利、衍生品须移除/替换受保护素材、Open Core 范围说明）。
  - `docs/assets/`：4 张去外框圆角化设置截图（`settings-*.png`、`feature-wheel.png`）+ 4 张直出 Retina 清晰度（`880×972`、`q=84`、**30fps**、圆角透明底）Animated WebP（`demo-01-notch.webp` ～ `demo-04-settings.webp`，单张 559 KB ～ 1.2 MB）；原始录屏与临时 MP4 保留在 `.gitignore` 的 `References/` 中未入库。
- **验证结果**：
  - **素材与在线预览**：用户已在 GitHub 分支预览页验收通过并授权合并推送 `main`。
- **下一步**：后续软件功能继续完善后，可再补充更详尽的特性介绍、Social Preview 封面图或仓库 About/Topics 标签。

### `refactor/backend-audit`（后端提醒计时、状态机与面板生命周期重构）

- **工作区**：`/Users/jeffrey/orca/workspaces/rest-eye-public/settings-ui`（基于本地 `main` `0550071`，**已快进合并到本地 `main`，尚未推送远程**）。
- **协作与边界**：通过 Codex CLI（`gpt-6.2-sol`，中档推理，替我审查模式）完成纯后端重构与死代码清理；严格保持前端视图、偏好键、`MascotMotion` 与刘海展开/收回动画与 `main`（`0550071`）完全一致。
- **改动要点**：
  - `ReminderModel` 从 [main.swift](../Sources/RestEye/main.swift) 独立拆出至 [ReminderModel.swift](../Sources/RestEye/ReminderModel.swift)，屏幕可用性检查直接编译生产源码。
  - 休息、眨眼和自动提醒统一改用单调时钟 `CountdownDeadline`，兼容既有 `Date` 测试调用。
  - 修复 1 项 P1 + 8 项 P2 后端问题：无刘海屏/合盖外接屏动态恢复菜单栏图标兜底（不改写用户偏好）、锁屏采样缺少字段时不覆盖锁屏通知状态、全屏临时暂停按前台应用 PID 隔离、全屏自动提醒策略不误杀手动休息、菜单栏隐藏休息面板可恢复、关闭中面板接续最新手动请求、统一停机清理监听器/计时器/面板，并清理死代码。
- **验证结果**：
  - **编译与自动检查**：`swift build -c release` 零警告通过；`Tests/check-screen-availability.py`、`ExtendedRestChecks`、`MascotMotionChecks`、`NotchGazeMotionChecks` 全部 `PASS`。
  - **本地试用包**：已重新构建并临时签名 `TestBuilds/Rest Eye Beta.app`（`local.rest-eye.beta`，含全部 17 张角色底图）。
  - **待验收项**：合盖外接无刘海屏、跨应用切换全屏等后端边界场景的实机验收；刘海静止态角落小弯钩留待后续独立小分支单独排查，不混入本轮后端重构。
- **下一步**：待后续确认发布时机后，再统一推送本地 `main` 到远程或打新版本标签。

### `feat/menubar-icon-toggle`（可隐藏菜单栏图标 + 刘海完整右键菜单）

- **工作区**：`/Users/jeffrey/orca/workspaces/rest-eye-public/feat-menubar-icon-toggle`（基于最新 `main` `3ccabbd`）。
- **代码提交**（**已合并到本地 `main`，尚未推送远程**）：
  - `fab7282` — `Allow hiding menu bar icon and add full native notch context menu`
- **改动要点**：
  - [main.swift](../Sources/RestEye/main.swift)：新增 `ReminderModel.showMenuBarIcon`（默认 `true`，持久化）；关闭时隐藏 `statusItem` 并关闭弹窗、强制锁定 `placement = .notch` 与 `hoverEnabled = true`、停止无意义菜单栏图标动画；新增 `applicationShouldHandleReopen` 兜底（再次打开应用自动唤出设置窗口，防失联）。
  - [NotchExperiment.swift](../Sources/RestEye/NotchExperiment.swift)：刘海右键菜单升级为方案 A 原生 `NSMenu`（含绿/橙圆点只读状态倒计时、暂停/继续提醒、全屏动态临时暂停、打开设置、退出休息一下，全部配 SF Symbol 图标）。
  - [RestSettingsView.swift](../Sources/RestEye/RestSettingsView.swift)：在「显示与场景」新增「在菜单栏显示图标」开关；关闭时自动置灰并禁用「提醒位置」「鼠标移到刘海时展开」「菜单栏动作」并更新说明文案。
- **验证结果**：
  - **编译与自动检查**：`swift build`（Debug）与 `swift build -c release`（Release）均零警告通过；`python3 Tests/check-screen-availability.py`、`MascotMotionChecks`、`NotchGazeMotionChecks`、`ExtendedRestChecks` 全部 `PASS`。
  - **独立本地试用包**：已构建并临时签名 `TestBuilds/menubar-icon-toggle-preview/Rest Eye Test.app`（Bundle ID：`local.rest-eye.menubar-toggle-test`，与正式版偏好隔离）。
  - **用户体验验收**：用户已在实机验收通过，已按授权合并到本地 `main`。

### `cfyofjackie/feat/mascot-animation`（新增 8 只小狗与 9 只小动物角色包）

- **工作区**：`/Users/jeffrey/orca/workspaces/rest-eye-public/feat-mascot-animation`（基于 `main` `3ccabbd`）
- **代码提交**（**已推送远程 `origin/cfyofjackie/feat/mascot-animation`，已合并进 `feat/settings-three-tabs` 联调**）：
  - `fecd17d` — `Add 8 dogs and 9 animals with shared live-eye rig and mascot grid`
    - **小狗组（8 只，小金毛保持原样不动）**：柯基（`corgi`）、哈士奇（`husky`）、法斗（`frenchie`）、贵宾犬（`poodle`）、秋田犬（`akita`）、巴哥犬（`pug`）、斑点狗（`dalmatian`，采用方案 A 暖浅灰白脸底凸显纯白眼白）、边牧（`borderCollie`，微提亮深毛并配浅色闭眼笑弧）。
    - **小动物组（9 只）**：大象（`elephant`）、小熊猫（`redPanda`）、狐狸（`fox`）、小鸡（`chick`）、考拉（`koala`）、大熊猫（`giantPanda`，黑眼圈上配浅色闭眼笑弧）、小鹿（`deer`）、小老虎（`tiger`）、小狮子（`lion`）。
    - **共享活眼骨架与设置页**：[DogPackView.swift](../Sources/RestEye/DogPackView.swift) 直接加载 `Sources/RestEye/Resources/Mascots/*.png`（17 张 480×400 高清无眼透明底图），在实测眼位叠加与小金毛一致的 `CatEyeOpening` + `MascotPupil` + 笑眼弧线。
- **验证结果**：
  - **编译与自动检查**：`swift build`、`swift build -c release`、`python3 Tests/check-screen-availability.py`、`MascotMotionChecks`、`NotchGazeMotionChecks`、`ExtendedRestChecks` 全部 `PASS`。
  - **用户体验验收**：用户已完成小狗组与小动物组测试版试用，并授权在 `feat/settings-three-tabs` 中与 `main`（含 `d3eaee8`）合并并重构为三标签页设置界面。

### `cfyofjackie/feat/notch-adjust`（刘海展开区专项更新）

- **工作区**：`/Users/jeffrey/orca/workspaces/rest-eye-public/feat-notch-adjust`（已先 fast-forward 对齐本地 `main` `7e992d8`）。
- **代码提交**（**已合并到本地 `main` `5622eb7`，尚未推送远程**）：
  1. `c7209f1` — `Make notch rest shortcuts optional and enlarge idle companion`：刘海日常展开默认隐藏 5 个快捷按钮，设置中可开启并持久化，隐藏按钮时角色为 108pt 布局。
  2. `efa760d` — `Add notch pupil tracking with 2.55s greeting and idle return`：固定眼区画布 `MascotPupil.swift`、2.55 秒 `.notchGreeting`、二维瞳孔跟随、鼠标停下停留 1 秒回中、移出回正与高刷显示同步。
  3. `39cda43` — `Refine notch copy rotation, time-adaptive window, and eye symmetry`：轮换文案 `NotchCopyDeck.swift`、随本机时段切换风景窗 `NotchWindowScene.swift`、三只角色眼中心与闭眼弧线对称居中。
  4. `15e99f5` — `Sharpen 108pt mascot rendering and smooth cat outline`：`MascotStage` 离屏绘制基准画布提升到 `144×120`；平滑 `CatOutline` 轮廓。
  5. `c71e62d` — `Avoid flashing looking-away invitation when ending rest early`：修复提前结束休息时闪现望远邀请与窗户界面的问题。
  6. `5d829c3` — `Transition to finished state when ending rest early`：新增 `EyeRestSession.finishEarly()`，提前结束平滑过渡到 `.finished` 结束动画与轮换文案。

### `cfyofjackie/settings-ui`（菜单栏弹窗与设置页 UI 优化，已合并 `main` 并发布 `v0.2.0`）

- **工作区**：`/Users/jeffrey/orca/workspaces/rest-eye-public/settings-ui`
- **代码提交**（**已合并 `main`、已推送远程并发布 `v0.2.0`**）：
  - `9785b5e`：`Refine menu bar popover and two-tab settings UI`
  - `ba09833`：`Polish settings UI with vertical magnetic wheel, monochrome and Liquid Glass themes`
  - `7f2240c`：`Merge main (notch-adjust) and add notch rest shortcut toggle to settings UI`
  - `854f738`：`Prepare v0.2.0 README and Info.plist`（版本标签 `v0.2.0` 指向此提交）
- **合并与改动要点**：
  - [main.swift](../Sources/RestEye/main.swift)：完整保留 `main` 的新版圆润 `CatOutline` / `CatView` 瞳孔跟随、`ReminderModel.showNotchShortcuts` 及同步订阅，同时保留 `settings-ui` 的极简双主题菜单栏弹窗、移除结束提示音、提醒间隔 5 分钟精细持久化与透明标题栏设置窗口（`548 × 655`）。
  - [RestSettingsView.swift](../Sources/RestEye/RestSettingsView.swift)：双标签页（「提醒与休息」/「外观与场景」）、纯黑白与 macOS 26 原生液态玻璃双外观、竖向磁吸滚轮（含触控板震动与 5 分钟精细刻度）与原生下拉双交互；在「展示与小猫」中新增固定占位的「刘海展开时显示休息快捷按钮」开关（切到菜单栏时置灰不跳动）。
  - [README.md](../README.md) 与 [RestEye-Info.plist](../Support/RestEye-Info.plist)：更新 `v0.2.0` 下载链接、功能描述与版本号 `0.2.0`。
- **验证结果**：
  - **编译与自动检查**：通用架构 `swift build -c release --arch arm64 --arch x86_64` 通过（`file` 校验包含 `arm64` + `x86_64`）；`python3 Tests/check-screen-availability.py`、`ExtendedRestChecks`、`MascotMotionChecks`、`NotchGazeMotionChecks` 全部 `PASS`。
  - **发布包与下载校验**：已构建并 ad-hoc 签名 `Releases/v0.2.0/Rest Eye.app`、`RestEye-0.2.0-macOS.dmg`（定制安装窗背景 + 128pt 图标 + 底部首次打开提示，SHA-256 `f97ff390…`）与 `RestEye-0.2.0-macOS.zip`（SHA-256 `7402dacf…`），匿名下载 SHA-256 校验全部一致。
  - **用户体验验收**：用户已完成实机验收并授权合并与发布 `v0.2.0`。
- **下一步**：
  1. 后续新任务（如角色迭代、功能整理、桌面图标或官网上线）从最新 `main` 另开任务分支。

### `feat/compact-wheel`（3 行对称刻度磁吸滚轮精修，已合并 `main` 并发布 `v0.2.1`）

- **工作区**：`/Users/jeffrey/orca/workspaces/rest-eye-public/settings-ui`
- **代码提交**（**已合并 `main`、已推送远程并发布 `v0.2.1`**）：
  - `cf4f14f`：`Refine 3-row symmetrical ruler magnetic wheel and compact English time units`（3 行对称长短刻度磁吸滚轮、英文紧凑单位 `min`/`sec`、`88pt` 胶囊，保留「刻度滚轮 / 原生下拉」双交互）
  - `ad2c3a7`：`Prepare v0.2.1 README and Info.plist`（版本标签 `v0.2.1` 指向此提交）
- **验证结果**：
  - **编译与自动检查**：通用架构 `swift build -c release --arch arm64 --arch x86_64` 通过；`Tests/check-screen-availability.py`、`ExtendedRestChecks`、`MascotMotionChecks`、`NotchGazeMotionChecks` 全部 `PASS`。
  - **发布包与下载校验**：已构建并 ad-hoc 签名通用架构 `Rest Eye.app` 并封装定制安装窗 `RestEye-0.2.1-macOS.dmg`（`128pt` 图标 + 底部首次打开提示，SHA-256 `e3b284ea…`）与 `RestEye-0.2.1-macOS.zip`（SHA-256 `7a3dc28a…`），匿名下载 SHA-256 校验全部一致。
  - **用户体验验收**：用户已完成实机验收并授权合并与发布 `v0.2.1`。
