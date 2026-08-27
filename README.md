# SizeUp for macOS

A native, lightweight, keyboard-driven window management desktop application built for Apple Silicon (`arm64`) on macOS 13+.

SizeUp resides in your Menu Bar, runs at login/startup, and lets you instantly position, resize, and move active windows across monitors using global shortcuts.

---

## ⌨️ Keyboard Shortcuts

| Shortcut | Key Combination | Action | Description |
| :--- | :--- | :--- | :--- |
| **`⌃⌥⌘M`** | `Control + Option + Command + M` | **Fullscreen** | Fills current display's visible work area (accounting for Dock & Menu Bar) |
| **`⌃⌥⌘C`** | `Control + Option + Command + C` | **Center 50%** | Reduces window size to 50% of screen dimensions and centers it |
| **`⌃⌥⌘←`** | `Control + Option + Command + Left Arrow` | **Left Half** | Fills the left 50% of current screen |
| **`⌃⌥⌘→`** | `Control + Option + Command + Right Arrow` | **Right Half** | Fills the right 50% of current screen |
| **`⌃⌥⌘↓`** | `Control + Option + Command + Down Arrow` | **Bottom Half** | Fills the bottom 50% of current screen |
| **`⌃⌥←`** | `Control + Option + Left Arrow` | **Move Screen Left** | Moves active window to the monitor on the left in multi-display setups |
| **`⌃⌥→`** | `Control + Option + Right Arrow` | **Move Screen Right** | Moves active window to the monitor on the right in multi-display setups |
| **`⌃⌥⌘↑`** | `Control + Option + Command + Up Arrow` | **Top Half** | Fills the top 50% of current screen |

---

## ✨ Features

- **Native Apple Silicon (`arm64`)**: Zero dependencies, ultra-low memory footprint (<15MB), zero background CPU usage.
- **Menu Bar Accessory**: Discrete icon in the macOS menu bar (`LSUIElement = true`) with clickable quick actions, Settings, and Quit.
- **Launch at Startup**: Integrated with Apple's modern `SMAppService` API (toggle via Menu Bar or Settings).
- **Multi-Monitor Support**: Seamlessly moves windows across displays while preserving relative proportions.
- **Carbon Global Hotkeys**: Direct, low-latency system hotkey registration (`RegisterEventHotKey`).
- **Interactive Settings Window**: Built with SwiftUI to configure startup preferences, test shortcuts, inspect display configurations, and check Accessibility permission status.

---

## 🚀 Building & Running

### Prerequisites
- macOS 13.0 or later (macOS Ventura, Sonoma, Sequoia, macOS 26)
- Xcode command line tools / Swift 5.9+

### Build App Bundle
```bash
make build
# or:
./scripts/build_app.sh
```

### Run App
```bash
make run
# or:
open build/SizeUp.app
```

### Install to Applications
```bash
make install
```

### Run Tests
```bash
make test
# or:
swift test
```

---

## 🔒 Accessibility Permissions

Window management on macOS requires **Accessibility Permissions** so the app can query and resize windows of other applications.

1. When you first launch SizeUp, macOS will prompt to grant Accessibility permissions.
2. If prompted, go to **System Settings > Privacy & Security > Accessibility** and ensure **SizeUp** is toggled **ON**.
3. SizeUp automatically detects when permission is granted without requiring an app restart.
