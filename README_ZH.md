<a id="readme-top"></a>

<div align="center">

<p>
  <a href="README.md">English</a> &nbsp;|&nbsp; <strong>简体中文</strong>
</p>

# Rest Eye · 休息一下

**住在 Mac 刘海与菜单栏里的护眼陪伴。**<br>
工作久了，它会探出头来，陪你看看远处、闭眼小憩，或跟着角色眨眨眼。

<p>
  <a href="https://github.com/cfyofjackie/resteye/releases/latest">
    <img src="https://img.shields.io/github/v/release/cfyofjackie/resteye?style=flat-square&color=F5C842&labelColor=1C1C1E" alt="Latest Release" />
  </a>
  <a href="https://github.com/cfyofjackie/resteye/releases">
    <img src="https://img.shields.io/github/downloads/cfyofjackie/resteye/total?style=flat-square&label=Downloads&color=34C759&labelColor=1C1C1E" alt="Total Downloads" />
  </a>
  <img src="https://img.shields.io/badge/macOS-13%2B-1C1C1E?style=flat-square&logo=apple&logoColor=white" alt="macOS 13+" />
  <img src="https://img.shields.io/badge/Arch-Apple%20Silicon%20%26%20Intel-1C1C1E?style=flat-square" alt="Universal Binary" />
  <img src="https://img.shields.io/badge/Built%20with-Swift-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift" />
</p>

<p>
  <a href="#-下载与安装"><strong>下载与安装</strong></a> ·
  <a href="#-功能演示">功能演示</a> ·
  <a href="#-界面与特性">界面与特性</a> ·
  <a href="#-隐私说明">隐私说明</a> ·
  <a href="#-从源码构建">从源码构建</a>
</p>

</div>

---

## 🎬 功能演示

<p align="center">
  <img src="docs/assets/demo-01-notch.webp" width="48%" alt="刘海探头与活眼跟随" />
  &nbsp;
  <img src="docs/assets/demo-02-look-away.webp" width="48%" alt="望远休息与随时间变换的风景窗" />
  <br />
  <sub><strong>左上</strong>：刘海探头与活眼跟随 &nbsp;·&nbsp; <strong>右上</strong>：望远休息与随时间变换的风景窗</sub>
</p>

<p align="center">
  <img src="docs/assets/demo-03-close-eyes.webp" width="48%" alt="闭眼小憩" />
  &nbsp;
  <img src="docs/assets/demo-04-settings.webp" width="48%" alt="磁吸刻度滚轮与 20 只陪伴角色" />
  <br />
  <sub><strong>左下</strong>：闭眼小憩 &nbsp;·&nbsp; <strong>右下</strong>：磁吸刻度滚轮与 20 只陪伴角色</sub>
</p>

---

## 📦 下载与安装

免费使用，核心代码开源。支持 **macOS 13 及以上**，通用架构适配 **Apple 芯片** 与 **Intel Mac**。

1. **[下载 RestEye-0.3.1-macOS.dmg](https://github.com/cfyofjackie/resteye/releases/download/v0.3.1/RestEye-0.3.1-macOS.dmg)**，打开后将 **Rest Eye** 拖入「Applications（应用程序）」。
2. 从「应用程序」启动 Rest Eye，点击菜单栏里的角色图标（或在刘海面板右键），即可查看下次提醒倒计时、暂停提醒或打开设置。
3. 需要 ZIP 格式或查看版本更新说明，请前往 [GitHub Releases](https://github.com/cfyofjackie/resteye/releases/latest)。

> [!NOTE]
> 当前版本未经 Apple 公证。若首次打开被系统拦截，确认下载自本仓库后，前往「系统设置」→「隐私与安全性」点按「仍要打开」即可正常使用。[查看 Apple 官方说明](https://support.apple.com/zh-cn/102445)

<p align="right"><a href="#readme-top">回到顶部 ⬆️</a></p>

---

## 🖼️ 界面与特性

<p align="center">
  <img src="docs/assets/settings-reminder.png" width="31%" alt="提醒与休息设置页" />
  &nbsp;
  <img src="docs/assets/settings-mascots.png" width="31%" alt="20 只陪伴角色" />
  &nbsp;
  <img src="docs/assets/settings-display.png" width="31%" alt="显示与场景设置页" />
</p>

<p align="center">
  <img src="docs/assets/feature-wheel.png" width="520" alt="3 行对称刻度磁吸滚轮特写" />
</p>

更多细节：

- **20 只活眼陪伴角色**：内置小猫、小金毛、比格、柯基、哈士奇、小熊猫、狐狸、考拉、小老虎等 20 只伙伴，全员共享实时瞳孔跟随与笑眼动画。
- **温柔克制的休息方式**：支持望远休息（配随本机时间切换天色的风景窗）、闭眼小憩、组合休息、定时轻眨眼提示与主动离屏长休息。
- **按应用隔离的全屏暂停**：全屏看视频时可针对当前应用临时暂停提醒，退出全屏后自动恢复，不误伤其他工作窗口。
- **清爽隐藏菜单栏图标**：支持隐藏菜单栏图标并搭配完整原生刘海右键菜单；无刘海屏或合盖外接显示器时自动恢复菜单栏入口，绝不失联。
- **原生 Mac 交互质感**：提供**纯黑白**与 **macOS 26 原生液态玻璃**双外观，支持带触控板微震反馈的 3 行对称刻度磁吸滚轮或原生下拉菜单。

<p align="right"><a href="#readme-top">回到顶部 ⬆️</a></p>

---

## 🔒 隐私说明

所有数据均留在你的 Mac 本地。**Rest Eye** 100% 本地原生运行，不联网、无统计追踪、无遥测上报，也绝不调用摄像头——眨眼提示仅为温柔的定时轻提醒，不会检测或拍摄你的眼睛。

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

---

## 📄 协议与使用说明

- **源代码**：除另有明确声明的内容外，本项目源代码采用 [MIT License](LICENSE) 开源，允许自由使用、修改、分发及商业使用。使用本软件的副本或实质性部分时，须保留原始版权声明及许可声明；欢迎注明项目来源（`github.com/cfyofjackie/resteye`）。
- **角色形象与美术素材**：本项目的陪伴角色插画（`Sources/RestEye/Resources/Mascots/`）、3 只原生绘制角色（小猫、小金毛、比格）的专属造型绘制代码、应用图标及宣传素材均**不属于 MIT 授权范围**，作者保留所有权利（All Rights Reserved）。允许随本项目进行个人使用、本地构建及开发测试；未经作者事先书面许可，分发基于本项目代码开发的衍生产品时，须移除或替换受保护的角色美术、专属绘制代码及品牌标识。具体范围见 [COPYRIGHT.md](COPYRIGHT.md)。
- **品牌声明**：**Rest Eye** 名称、Logo 及相关品牌标识不包含在 MIT 授权范围内。未经许可，不得将其作为其他产品的品牌标识，或暗示与原项目存在官方关联或背书。
- **开源范围**：Rest Eye 采用开放核心（Open Core）模式。核心护眼功能的源代码采用 MIT 协议开源，当前版本随附 20 只基础陪伴角色，其形象与美术素材适用上述独立版权条款；未来的进阶功能及新增角色包可能会以闭源或商业授权方式独立提供。
