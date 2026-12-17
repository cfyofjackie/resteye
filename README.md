<div align="center">

# Rest Eye · 休息一下

**住在 Mac 刘海与菜单栏里的护眼陪伴。**<br>
工作久了，它会探出头来，陪你看看远处、闭眼小憩，或跟着角色眨眨眼。

<p>
  <a href="https://github.com/cfyofjackie/resteye/releases/latest">
    <img src="https://img.shields.io/github/v/release/cfyofjackie/resteye?style=flat-square&color=F5C842&labelColor=1C1C1E" alt="Latest Release" />
  </a>
  <img src="https://img.shields.io/badge/macOS-13%2B-1C1C1E?style=flat-square&logo=apple&logoColor=white" alt="macOS 13+" />
  <img src="https://img.shields.io/badge/Arch-Apple%20Silicon%20%26%20Intel-1C1C1E?style=flat-square" alt="Universal Binary" />
  <img src="https://img.shields.io/badge/Built%20with-Swift-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift" />
</p>

<p>
  <a href="#-下载与上手"><strong>下载 macOS 版</strong></a> ·
  <a href="#-功能演示">功能演示</a> ·
  <a href="#-界面预览">界面预览</a> ·
  <a href="#-从源码构建">从源码构建</a>
</p>

</div>

---

## 🎬 功能演示

<table>
  <tr>
    <td align="center" width="50%">
      <strong>1. 刘海探头与活眼跟随</strong>
      <br />
      <sub>鼠标移到刘海即可展开互动，瞳孔随鼠标灵动跟随</sub>
      <br /><br />

https://github.com/user-attachments/assets/f8b0ec24-7f73-410c-8308-432a5e341cd2

    </td>
    <td align="center" width="50%">
      <strong>2. 望远休息与随时间变换的风景窗</strong>
      <br />
      <sub>展开随本机时段切换天色的风景窗，陪你看看远处</sub>
      <br /><br />

https://github.com/user-attachments/assets/0cec3574-984c-4b8b-9252-98275378c3ca

    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <strong>3. 闭眼小憩</strong>
      <br />
      <sub>随时开启短暂闭眼小憩，结束后用笑眼温柔提示</sub>
      <br /><br />

https://github.com/user-attachments/assets/68c2bc57-704d-4f16-a309-fd392ae80517

    </td>
    <td align="center" width="50%">
      <strong>4. 磁吸刻度滚轮与 20 只陪伴角色</strong>
      <br />
      <sub>3 行对称刻度磁吸滚轮，20 只活眼伙伴一键切换</sub>
      <br /><br />

https://github.com/user-attachments/assets/37b7b6da-4063-459c-a566-6368d138aa1a

    </td>
  </tr>
</table>

---

## 🖼️ 界面预览

设置页采用「提醒与休息」「陪伴角色」「显示与场景」三标签页，提供**纯黑白**与 **macOS 26 原生液态玻璃**双外观，并支持隐藏菜单栏图标搭配完整原生刘海右键菜单（无刘海或合盖接外接屏时自动恢复菜单栏入口）。

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/assets/settings-reminder.png" alt="提醒与休息设置页" />
      <br />
      <sub><strong>提醒与休息</strong>：望远、眨眼与离屏长休息</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/assets/settings-mascots.png" alt="20 只陪伴角色" />
      <br />
      <sub><strong>20 只陪伴角色</strong>：全员共享活眼跟随</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/assets/settings-display.png" alt="显示与场景设置页" />
      <br />
      <sub><strong>显示与场景</strong>：刘海、全屏策略与液态玻璃外观</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/feature-wheel.png" width="540" alt="3 行对称刻度磁吸滚轮特写" />
  <br />
  <sub>3 行对称刻度磁吸滚轮：支持触控板微震反馈与 5 分钟精细调节</sub>
</p>

---

## 📦 下载与上手

支持 **macOS 13 及以上**，通用架构适配 **Apple 芯片** 与 **Intel Mac**。

1. **[下载 RestEye-0.3.0-macOS.dmg](https://github.com/cfyofjackie/resteye/releases/download/v0.3.0/RestEye-0.3.0-macOS.dmg)**，打开后将 **Rest Eye** 拖入「Applications（应用程序）」。
2. 从「应用程序」启动 Rest Eye，点击菜单栏里的角色图标（或在刘海面板右键），即可查看下次提醒倒计时、暂停提醒或打开设置。
3. 在设置中选择提醒间隔、陪伴角色、休息方式与展示位置；支持按前台应用隔离的全屏临时暂停，无打扰更省心。

> [!NOTE]
> 当前版本未经 Apple 公证。若首次打开被系统拦截，确认下载自本仓库后，前往「系统设置」→「隐私与安全性」点按「仍要打开」即可正常使用。[查看 Apple 官方说明](https://support.apple.com/zh-cn/102445)

需要 ZIP 格式或想查看历史版本更新说明，请前往 [GitHub Releases](https://github.com/cfyofjackie/resteye/releases/latest)。

---

## 🛠️ 从源码构建

<details>
<summary>展开查看构建命令、自动化检查与官网预览说明</summary>

<br />

在装有 Swift 工具链的 Mac 上运行：

```bash
swift build -c release
```

- 应用配置文件位于 [Support/RestEye-Info.plist](Support/RestEye-Info.plist)。
- 现有的时序、角色动作、瞳孔跟随和屏幕状态检查位于 [Tests/](Tests/)。
- 开发协作、分支选择及新会话交接见 [docs/HANDOFF.md](docs/HANDOFF.md)。
- 官网筹备中，可直接在浏览器打开本地的 [Website/index.html](Website/index.html) 预览产品介绍与刘海互动。

</details>
