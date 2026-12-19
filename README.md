<div align="center">

<p>
  <strong>English</strong> &nbsp;|&nbsp; <a href="README_ZH.md">简体中文</a>
</p>

# Rest Eye

**A gentle eye-care companion living in your Mac's notch & menu bar.**<br>
When you've been staring at the screen for a while, it peeks out to remind you to look into the distance, close your eyes, or blink along.

<p>
  <a href="https://github.com/cfyofjackie/resteye/releases/latest">
    <img src="https://img.shields.io/github/v/release/cfyofjackie/resteye?style=flat-square&color=F5C842&labelColor=1C1C1E" alt="Latest Release" />
  </a>
  <img src="https://img.shields.io/badge/macOS-13%2B-1C1C1E?style=flat-square&logo=apple&logoColor=white" alt="macOS 13+" />
  <img src="https://img.shields.io/badge/Arch-Apple%20Silicon%20%26%20Intel-1C1C1E?style=flat-square" alt="Universal Binary" />
  <img src="https://img.shields.io/badge/Built%20with-Swift-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift" />
</p>

<p>
  <a href="#-download--quick-start"><strong>Download for macOS</strong></a> ·
  <a href="#-demos">Demos</a> ·
  <a href="#-screenshots">Screenshots</a> ·
  <a href="#-build-from-source">Build from Source</a>
</p>

</div>

---

## 🎬 Demos

<p align="center">
  <img src="docs/assets/demo-01-notch.webp" width="48%" alt="Notch hover & live pupil tracking" />
  &nbsp;
  <img src="docs/assets/demo-02-look-away.webp" width="48%" alt="Look-away rest & time-adaptive window" />
  <br />
  <sub><strong>Top-left</strong>: Notch hover &amp; live pupil tracking &nbsp;·&nbsp; <strong>Top-right</strong>: Look-away rest &amp; time-adaptive window</sub>
</p>

<p align="center">
  <img src="docs/assets/demo-03-close-eyes.webp" width="48%" alt="Close-eyes rest" />
  &nbsp;
  <img src="docs/assets/demo-04-settings.webp" width="48%" alt="Magnetic ruler wheel & 20 companions" />
  <br />
  <sub><strong>Bottom-left</strong>: Close-eyes break &nbsp;·&nbsp; <strong>Bottom-right</strong>: Magnetic ruler wheel &amp; 20 companions</sub>
</p>

---

## 🖼️ Screenshots

Three-tab Settings (**Reminders**, **Companions**, **Display & Scenes**) featuring **Monochrome** and native **macOS 26 Liquid Glass** appearances, 20 companions with shared live-eye tracking, and an optional hidden menu bar icon paired with a full native notch context menu (automatically restored on non-notch or clamshell external displays).

<p align="center">
  <img src="docs/assets/settings-reminder.png" width="31%" alt="Reminders & Rest settings" />
  &nbsp;
  <img src="docs/assets/settings-mascots.png" width="31%" alt="20 Companions" />
  &nbsp;
  <img src="docs/assets/settings-display.png" width="31%" alt="Display & Scenes settings" />
</p>

<p align="center">
  <img src="docs/assets/feature-wheel.png" width="520" alt="3-row symmetrical magnetic ruler wheel" />
</p>

---

## 📦 Download & Quick Start

Requires **macOS 13 or later** (Universal binary for **Apple Silicon** & **Intel** Macs).

1. **[Download RestEye-0.3.1-macOS.dmg](https://github.com/cfyofjackie/resteye/releases/download/v0.3.1/RestEye-0.3.1-macOS.dmg)** and drag **Rest Eye** into your `Applications` folder.
2. Launch **Rest Eye** from Applications. Click the companion icon in the menu bar (or right-click the notch panel) to check the countdown, pause reminders, or open Settings.
3. Customize reminder intervals, pick from 20 companions, choose your rest mode, and configure per-app fullscreen pause behavior.

> [!NOTE]
> This release is not yet notarized by Apple. If macOS blocks the first launch, verify it was downloaded from this repository, then go to **System Settings → Privacy & Security** and click **Open Anyway**. [Apple Support Guide](https://support.apple.com/en-us/102445)

Looking for the `.zip` archive or release notes? Visit [GitHub Releases](https://github.com/cfyofjackie/resteye/releases/latest).

---

## 🛠️ Build from Source

<details>
<summary>Show build commands, automated checks, and local website preview</summary>

<br />

On a Mac with the Swift toolchain installed:

```bash
swift build -c release
```

- App bundle configuration: [Support/RestEye-Info.plist](Support/RestEye-Info.plist)
- Automated timing, mascot motion, pupil tracking, and screen-availability checks: [Tests/](Tests/)
- Development handoff & branch workflow (Chinese): [docs/HANDOFF.md](docs/HANDOFF.md)
- Website preview: open [Website/index.html](Website/index.html) locally in your browser to try the interactive notch preview.

</details>
