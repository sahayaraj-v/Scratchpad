# Tiny Text Editor

A lightweight, native macOS menu bar scratchpad built with SwiftUI and AppKit (`MenuBarExtra`).

## Features

- **Menu Bar Only**: Lives quietly in the macOS menu bar (`LSUIElement = true`, no Dock icon).
- **Click to Expand**: Opens a distraction-free popover editor with instant keyboard focus.
- **Auto-Save**: Automatically saves your notes as plain text to `~/Library/Application Support/TinyTextEditor/notes.txt` as you type.
- **Native Editing**: Full macOS undo/redo (`⌘Z` / `⇧⌘Z`), find bar (`⌘F`), font size controls, monospace/sans-serif toggle, copy all, and word/character count.
- **Start at Login**: Registers automatically with macOS Login Items (`SMAppService.mainApp`) on first launch when run as a `.app` bundle, with a toggle in the footer.

## Requirements

- macOS 13.0 (Ventura) or later
- Xcode Command Line Tools (`xcode-select --install`) or Xcode

## Build & Install

```bash
# Build TinyTextEditor.app into ./build/
./scripts/build_app.sh

# Build, install to /Applications, and launch
./scripts/build_app.sh --install --open
```

## Notes Storage

Your scratchpad is stored as plain UTF-8 text at:

```text
~/Library/Application Support/TinyTextEditor/notes.txt
```
