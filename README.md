# Scratchpad

A lightweight, native macOS menu bar scratchpad built with SwiftUI and AppKit.

<p align="center">
  <img src="screenshot.png" alt="Scratchpad popover in macOS menu bar" width="420" />
</p>

## Features

- **Menu Bar Only**: Lives quietly in the macOS menu bar (`LSUIElement = true`, no Dock icon) with a custom scratchpad icon.
- **Global Hotkey**: Set an optional system-wide keyboard shortcut to toggle Scratchpad from any app—no Accessibility permission required.
- **Instant Focus & Auto-Save**: Opens with immediate keyboard focus and saves plain text automatically to `~/Library/Application Support/Scratchpad/notes.txt` as you type.
- **Native Editing**: Full macOS undo/redo (`⌘Z` / `⇧⌘Z`), inline find bar (`⌘F`), monospace/sans-serif font toggle, font size controls, copy all, clear note, and live word/character count.
- **Start at Login**: Registers with macOS Login Items (`SMAppService.mainApp`) when run as a `.app` bundle, with a checkbox in the footer.

## Usage

### Opening & Closing Scratchpad
- Click the **Scratchpad** icon in the macOS menu bar to open or close the popover.
- If you have configured a global hotkey, press it from any application to open Scratchpad, and press it again to dismiss and return focus to your previous app.

### Setting a Global Hotkey
1. Open Scratchpad and click **Add Hotkey** (or the current shortcut badge) in the bottom-left corner.
2. Press any shortcut that includes `⌘`, `⌥`, or `⌃` (for example `⌥Space`, `⌘D`, or `⌥⌘N`), or press any function key (`F1`–`F20`).
3. Press `Esc` while recording to cancel without changing your hotkey.
4. Click the `×` button next to the shortcut badge (or press `⌫` while recording) to remove the hotkey.

### Toolbar & Editing Shortcuts
| Action | Control / Shortcut |
| --- | --- |
| Toggle Monospace / Sans-Serif | `</>` / `Aa` button in header |
| Decrease / Increase Font Size | `A-` / `A+` buttons in header (10pt – 24pt) |
| Copy All | Copy button in header |
| Clear Note | Trash button in header (asks for confirmation) |
| Find in Note | `⌘F` |
| Undo / Redo | `⌘Z` / `⇧⌘Z` |
| Start at Login | Checkbox in footer |
| Quit Scratchpad | `Quit` button or `⌘Q` |

## Requirements

- macOS 13.0 (Ventura) or later
- Xcode Command Line Tools (`xcode-select --install`) or Xcode

## Build & Install

```bash
# Build Scratchpad.app into ./build/
./scripts/build_app.sh

# Build, install to /Applications, and launch
./scripts/build_app.sh --install --open
```

## Notes Storage

Your scratchpad is stored as plain UTF-8 text at:

```text
~/Library/Application Support/Scratchpad/notes.txt
```

If you previously used **Tiny Text Editor**, existing notes at `~/Library/Application Support/TinyTextEditor/notes.txt` are automatically migrated on first launch.
