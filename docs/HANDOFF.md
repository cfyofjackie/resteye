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

### `cfyofjackie/feat/notch-adjust`（刘海展开区专项更新）

- **工作区**：`/Users/jeffrey/orca/workspaces/rest-eye-public/feat-notch-adjust`（已先 fast-forward 对齐本地 `main` `7e992d8`）。
- **代码提交**（均仅本地提交，**未推送远程、未合并到 `main`**）：
  1. `c7209f1` — `Make notch rest shortcuts optional and enlarge idle companion`：移植参考一（`5ccecc6..479fd04`），刘海日常展开默认隐藏 5 个快捷按钮，设置中可开启并持久化，维持展开尺寸与同步命中范围，隐藏按钮时角色为 108pt 布局。
  2. `efa760d` — `Add notch pupil tracking with 2.55s greeting and idle return`：移植参考二（`479fd04..230ad9d`，Beta 10），保留固定眼区画布 `MascotPupil.swift`、2.55 秒 `.notchGreeting`、二维瞳孔跟随、鼠标停下停留 1 秒回中、移出回正与高刷显示同步。
  3. `39cda43` — `Refine notch copy rotation, time-adaptive window, and eye symmetry`：新增不连续重复的轮换文案 `NotchCopyDeck.swift`（日常悬停 3 句、休息完成 2 组、眨眼提醒 3 组）；新增随本机时段自动切换晴昼/晚霞/星月夜空的质感风景窗 `NotchWindowScene.swift`；三只角色眼中心与闭眼弧线对称居中（`0.365 / 0.635`）并在 45° 斜看时增加柔和白边余量；保留 Public 现有菜单栏、计时与提醒行为。
  4. `15e99f5` — `Sharpen 108pt mascot rendering and smooth cat outline`：将 `MascotStage` 离屏绘制基准画布从 `84×70` 提升到 `144×120`，彻底消除 108pt 放大及金毛/比格 `visualScale` 下的位图拉伸发虚；修复 `CatOutline` 脸颊两侧与耳尖控制点切线不连续导致的凹折与平角。
  5. `c71e62d` — `Avoid flashing looking-away invitation when ending rest early`：修复点击「结束计时 / 结束示范 / 稍后提醒」时因提前 `session.cancel()` 将阶段重置为 `.invitation` 导致面板收起前闪现「一起看看窗外吧」与窗户界面的问题。
  6. `5d829c3` — `Transition to finished state when ending rest early`：新增 `EyeRestSession.finishEarly()`，点击「结束计时 / 结束这次计时 / 结束示范」时先平滑过渡到 `.finished` 结束动画与轮换结束文案（停留约 3 秒自动收起，或点「收起来」立即关闭；提前结束不触发完成提示音）；准备倒计时中的「稍后提醒」仍直接关闭并延后提醒。
- **验证结果**：
  - **编译与自动检查**：`swift build`（Debug）与 `swift build -c release`（Release）均零警告通过；`python3 Tests/check-screen-availability.py`、`MascotMotionChecks`、`NotchGazeMotionChecks`、`ExtendedRestChecks` 全部 `PASS`。
  - **本地独立试用包**：已构建并临时签名 `TestBuilds/notch-adjust-preview/Rest Eye Test.app`（Bundle ID：`local.rest-eye.notch-adjust-test`，与正式版及旧测试版偏好隔离；未覆盖或重启正式版 `Rest Eye.app`）。
  - **用户体验验收**：待用户在真实刘海上验收按钮开关、面板尺寸、轮换文案位置、随时间变化窗户质感、眼洞居中与瞳孔渲染、2.55 秒迎宾交接及 1 秒停留回中。
- **下一步**：
  1. 在真实刘海上试用 `TestBuilds/notch-adjust-preview/Rest Eye Test.app`。
  2. 如有窗户质感、文案或间距微调，继续在 `cfyofjackie/feat/notch-adjust` 迭代；验收通过后再按授权合并 `main` 并决定是否推送/发版。
