<div align="center">
  <img src="./assets/icon-preview.png" width="112" height="112" alt="Trash Hoop Icon" />
  <h1>Trash Hoop</h1>
  <p><strong>A playful native macOS desktop floating trash cleaner — aim unwanted files, take the shot, swish the net, and keep your Desktop spotless.</strong></p>
  <p>
    <strong>English</strong> · <a href="./README_ZH.md">简体中文</a>
  </p>
  <p>
    <img src="https://img.shields.io/badge/macOS-13%2B-111318?style=flat-square&logo=apple&logoColor=white" alt="macOS 13+" />
    <img src="https://img.shields.io/badge/Swift-Native%20AppKit-FF5B22?style=flat-square&logo=swift&logoColor=white" alt="Swift" />
    <img src="https://img.shields.io/badge/Dependencies-Zero-10B981?style=flat-square" alt="Zero Dependencies" />
    <img src="https://img.shields.io/badge/License-MIT-6366F1?style=flat-square" alt="MIT License" />
  </p>
</div>

---

## Preview

| Light Mode (Backboard Default) | Dark Mode |
| :---: | :---: |
| <img src="./docs/preview-light.png" width="360" alt="Trash Hoop Light Mode" /> | <img src="./docs/preview-dark.png" width="360" alt="Trash Hoop Dark Mode" /> |

Inspired by **Jorge Molina (`@jm_fuster`)**'s viral Figma Community backboard dropzone Riff — reimagined as a real, native macOS desktop trash utility.

---

## Highlights

- **Real-Time Aiming & Parabolic Shot Physics**: Drag any file or folder from your Desktop or Finder over the window to project a live orange dotted aim arc from your cursor straight into the rim. Release anywhere on the court to launch the file card (with its real file-type badge: `PDF`, `PNG`, `MP4`, `ZIP`, `DIR`, etc.) through the hoop.
- **3D Rim Depth & Spring-Physics Net**: Front/back rim z-layering ensures cards visibly pass *inside* the orange hoop, deforming a 60fps damped-spring diamond mesh net accompanied by synthesized Web Audio backboard thud + net swish SFX (mutable).
- **Multi-File Rapid Shootout & App Icon Drops**: Toss a whole batch of Desktop clutter at once for a rapid-fire combo (`+1`, `+1`, `+1`), or drag files straight onto `Trash Hoop.app` on your Desktop. Click anywhere in the empty court to take a practice shot.
- **100% Safe & Reversible macOS Trash**:
  - Uses Apple's native `FileManager.trashItem(at:resultingItemURL:)` — files always go safely to macOS System Trash (`~/.Trash`), never `rm -rf`.
  - Protected system directories (`/`, `~`, `~/Desktop`, `/Applications`, and `Trash Hoop.app` itself) are automatically guarded against accidental drops.
  - **One-Click Undo (`⌘Z`)**: Instantly restores the last trashed file right back to its exact original folder.
  - **Two-Step Empty Trash**: Quick Finder Trash shortcut plus an armed two-click `Empty` confirmation.
- **Native Desktop Widget Ergonomics**:
  - Always-on-top floating toggle (`📌 Pin` / `⌘T`) so it stays ready while you clean up Desktop clutter.
  - Live menu bar counter (`🏀 0`) and Light / Dark theme toggle.
  - **Zero runtime dependencies** — pure native Swift (`Cocoa` + `WebKit`, ~180 KB Mach-O binary, zero Electron bloat, no background server or ports).

---

## Quick Start

### Option 1: Download Prebuilt App
Download `Trash-Hoop-v1.0.0-macOS-arm64.zip` from [Releases](../../releases/latest), unzip, and move **`Trash Hoop.app`** to your `Desktop` or `Applications` folder.

> **Note (unsigned local build):** On first open, if macOS shows an unverified developer prompt, run:
> ```bash
> xattr -dr com.apple.quarantine "/Users/$USER/Desktop/Trash Hoop.app"
> ```
> or right-click `Trash Hoop.app` → **Open**.

### Option 2: Build from Source (5 Seconds, Zero Dependencies)
Requires macOS 13+ with Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/STARKTANG108/trash-hoop.git
cd trash-hoop

# Build into ./build/Trash Hoop.app
./build.sh

# Or build and install directly onto your Desktop / Applications
./build.sh --install-desktop
# ./build.sh --install-apps
```

---

## Keyboard Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `⌘Z` | Undo last trashed file (restore to original path) |
| `⌘T` | Toggle Always-on-Top floating mode |
| `⌘O` | Open macOS Trash in Finder |
| `⌘W` | Hide window to menu bar (`🏀`) |
| `⌘Q` | Quit Trash Hoop |
| Double-click Scoreboard | Reset session counter |

---

## Architecture

```text
trash-hoop/
├── src/
│   ├── main.swift        # Native AppKit window, NSDraggingDestination, FileManager.trashItem, Undo stack, NSStatusItem
│   ├── index.html        # Backboard UI, 60fps spring-physics SVG net, parabolic shot engine, Web Audio swish synth
│   └── Info.plist        # macOS bundle manifest & universal file/folder drop registration
├── assets/
│   ├── icon.svg          # Vector source icon
│   └── AppIcon.icns      # macOS Retina icon bundle
├── docs/
│   ├── preview-light.png
│   └── preview-dark.png
├── build.sh              # One-command Swift build & codesign script
└── LICENSE               # MIT License
```

---

## Credits & License

- Visual interaction concept inspired by [Jorge Molina (`@jm_fuster`)](https://www.figma.com/community)'s Figma Community backboard upload Riff.
- Released under the [MIT License](./LICENSE).
