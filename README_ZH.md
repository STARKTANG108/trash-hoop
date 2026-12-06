<div align="center">
  <img src="./assets/icon-preview.png" width="112" height="112" alt="Trash Hoop 图标" />
  <h1>Trash Hoop · 桌面垃圾投篮</h1>
  <p><strong>一款超解压的原生 macOS 桌面悬浮垃圾清理器 —— 把桌面不要的文件瞄准篮筐扔进去，刷网入筐、计分跳动，一键安全清理桌面。</strong></p>
  <p>
    <a href="./README.md">English</a> · <strong>简体中文</strong>
  </p>
  <p>
    <img src="https://img.shields.io/badge/macOS-13%2B-111318?style=flat-square&logo=apple&logoColor=white" alt="macOS 13+" />
    <img src="https://img.shields.io/badge/Swift-原生%20AppKit-FF5B22?style=flat-square&logo=swift&logoColor=white" alt="Swift" />
    <img src="https://img.shields.io/badge/依赖-零第三方依赖-10B981?style=flat-square" alt="零依赖" />
    <img src="https://img.shields.io/badge/开源协议-MIT-6366F1?style=flat-square" alt="MIT License" />
  </p>
</div>

---

## 效果预览

| 浅色模式（默认篮板风格） | 深色模式 |
| :---: | :---: |
| <img src="./docs/preview-light.png" width="360" alt="Trash Hoop 浅色模式" /> | <img src="./docs/preview-dark.png" width="360" alt="Trash Hoop 深色模式" /> |

视觉交互灵感来自 **Jorge Molina (`@jm_fuster`)** 在 Figma Community 走红的篮球篮板 Dropzone 动效模板，完整落地为原生 macOS 桌面实用工具。

---

## 核心特性

- **实时抛物线瞄准 & 物理投篮动效**：从桌面或访达拖动任意文件/文件夹悬停在窗口上时，会自动投射一条实时橙色虚线抛物线瞄准轨；无论直接丢进虚线篮板区，还是在下方任意空白处松手「远投」，文件卡片都会带着真实格式角标（`PDF` / `PNG` / `MP4` / `ZIP` / `DIR` 等）按真实抛物线打板/空心入网。
- **前后 3D 篮筐分层 + 60fps 弹簧物理篮网**：篮筐前后独立分层，文件卡片真实穿过橙色篮筐内部并撑动动态菱形网绳，配合纯 Web Audio 合成的打板声与刷网音效（支持一键静音）以及 **`+1`** 浮标计分动画。
- **多文件连投 & 拖到桌面图标即投篮**：一次拖入多个杂乱文件会自动触发连续投篮连击，也支持直接把桌面文件拖到桌面的 `Trash Hoop.app` 图标上自动弹窗投篮；点击窗口空白处还能随时「试投」体验物理手感（不计入真实清理计数）。
- **100% 安全可逆的 macOS 原生废纸篓机制**：
  - 底层调用 Apple 原生 `FileManager.trashItem`，绝不直接物理粉碎，所有文件均安全移入系统废纸篓。
  - 内置系统保护白名单，自动拦截根目录、`Desktop`、`Applications` 及本应用自身，防止误拖。
  - **一键撤回（`⌘Z`）**：点底部 **`↩ 撤回`** 即可将刚刚扔进废纸篓的文件原路恢复回桌面原位置。
  - **二次确认清空废纸篓**：底部快捷打开访达废纸篓，点「清空」需二次确认才彻底释放空间。
- **超轻量原生桌面体验**：
  - 默认支持 **`📌 置顶`** 桌面悬浮（`⌘T`）、深/浅双色切换、顶部菜单栏实时常驻 **`🏀 0`** 投篮计数。
  - 纯原生 Swift（`Cocoa` + `WebKit`），编译产物不到 200 KB，无 Electron 内存开销、无后台端口依赖。

---

## 快速开始

### 方式一：直接下载预编译版本
前往 [Releases](../../releases/latest) 下载 `Trash-Hoop-v1.0.0-macOS-arm64.zip`，解压后将 **`Trash Hoop.app`** 拖到桌面或应用程序目录即可双击使用。

> **首次打开提示说明**：因开源版采用本地自签名，若 macOS 提示“无法验证开发者”，右键点击 `Trash Hoop.app` → **打开**，或在终端执行一次：
> ```bash
> xattr -dr com.apple.quarantine "$HOME/Desktop/Trash Hoop.app"
> ```

### 方式二：5 秒零依赖本地源码编译
仅需 macOS 13+ 与 Xcode Command Line Tools（`xcode-select --install`）：

```bash
git clone https://github.com/STARKTANG108/trash-hoop.git
cd trash-hoop

# 编译到 ./build/Trash Hoop.app
./build.sh

# 或直接编译并安装到桌面 / 应用程序目录
./build.sh --install-desktop
# ./build.sh --install-apps
```

---

## 快捷键一览

| 快捷键 | 功能 |
| :--- | :--- |
| `⌘Z` | 撤回上次清理的文件（恢复至原路径） |
| `⌘T` | 切换窗口始终置顶（浮窗模式） |
| `⌘O` | 在访达中打开系统废纸篓 |
| `⌘W` | 隐藏窗口到顶部菜单栏（`🏀`） |
| `⌘Q` | 完全退出 Trash Hoop |
| 双击右上角计分板 | 归零本次投篮计数 |

---

## 致谢与协议

- 交互设计灵感致敬 Figma Community 作者 **Jorge Molina (`@jm_fuster`)** 的 backboard upload Riff。
- 本项目基于 [MIT License](./LICENSE) 开源。
