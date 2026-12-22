<a id="readme-top"></a>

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
  <a href="https://github.com/cfyofjackie/resteye/releases">
    <img src="https://img.shields.io/github/downloads/cfyofjackie/resteye/total?style=flat-square&label=Downloads&color=34C759&labelColor=1C1C1E" alt="Total Downloads" />
  </a>
  <img src="https://img.shields.io/badge/macOS-13%2B-1C1C1E?style=flat-square&logo=apple&logoColor=white" alt="macOS 13+" />
  <img src="https://img.shields.io/badge/Arch-Apple%20Silicon%20%26%20Intel-1C1C1E?style=flat-square" alt="Universal Binary" />
  <img src="https://img.shields.io/badge/Built%20with-Swift-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift" />
</p>

<p>
  <a href="#-install"><strong>Install</strong></a> ·
  <a href="#-demos">Demos</a> ·
  <a href="#-screenshots--highlights">Features</a> ·
  <a href="#-privacy">Privacy</a> ·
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

## 📦 Install

Free to use with an open-source core, for **macOS 13 Ventura and later** (Universal binary for **Apple Silicon** & **Intel** Macs).

1. **[Download RestEye-0.3.2-macOS.dmg](https://github.com/cfyofjackie/resteye/releases/download/v0.3.2/RestEye-0.3.2-macOS.dmg)** and drag **Rest Eye** into your `Applications` folder.
2. Launch **Rest Eye** from Applications. Click the companion icon in the menu bar (or right-click the notch panel) to view the next countdown, pause reminders, or open Settings.
3. Looking for the `.zip` archive or release notes? Grab them from [GitHub Releases](https://github.com/cfyofjackie/resteye/releases/latest).

> [!NOTE]
> This release is not yet notarized by Apple. If macOS blocks the first launch, verify it was downloaded from this repository, then go to **System Settings → Privacy & Security** and click **Open Anyway**. [Apple Support Guide](https://support.apple.com/en-us/102445)

<p align="right"><a href="#readme-top">Back to top ⬆️</a></p>

---

## 🖼️ Screenshots & Highlights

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

Plus:

- **20 live-eye companions:** Cat, Golden Retriever, Beagle, Corgi, Husky, Red Panda, Fox, Koala, Tiger, and more — all sharing real-time pupil tracking and smiling rest animations.
- **Thoughtful rest modes:** Look-away breaks with a time-adaptive window scene, close-eyes breaks, combined rests, gentle blink reminders, and manual away-from-screen breaks.
- **Unobtrusive fullscreen behavior:** Temporarily pause reminders for the current fullscreen app without affecting others; automatically resumes when you exit fullscreen.
- **Clean menu bar option:** Hide the menu bar icon and control everything via the native notch right-click menu (automatically restores the menu bar icon on non-notch or clamshell external displays).
- **Native macOS aesthetics:** Switch between **Monochrome** and native **macOS 26 Liquid Glass** themes, with a tactile 3-row magnetic ruler wheel or native dropdown pickers.

<p align="right"><a href="#readme-top">Back to top ⬆️</a></p>

---

## 🔒 Privacy

Nothing leaves your Mac. **Rest Eye** runs 100% locally with no network requests, no analytics, no telemetry, and no camera access — blink reminders are gentle timed nudges and never watch your eyes.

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

---

## 📄 License & Usage

- **Source code:** Unless otherwise noted, the source code is licensed under the [MIT License](LICENSE). You are free to use, modify, and distribute it; copies or substantial portions of the software must retain the original copyright notice and license text. Linking back to `github.com/cfyofjackie/resteye` is appreciated.
- **Companion artwork & character designs:** All companion illustrations (`Sources/RestEye/Resources/Mascots/`), character-specific drawing code for the 3 natively drawn companions, icons, and promotional media are **excluded from the MIT License** and remain **All Rights Reserved**. They may be used for personal use, local builds, and development of this repository; if you distribute a derivative product without prior written permission, you must remove or replace these protected assets and branding. See [COPYRIGHT.md](COPYRIGHT.md) for details.
- **Branding:** The **Rest Eye** name, logo, and brand identifiers are not covered by the MIT License and may not be used to brand other products or imply official endorsement.
- **Open-core scope:** Rest Eye follows an open-core model. Core eye-care functionality is open-sourced under the MIT License, and the current 20 companions are included in this repository under the separate artwork terms above. Future advanced features and additional companion packs may be offered separately under closed-source or commercial terms.
