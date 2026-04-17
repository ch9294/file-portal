# File Portal

File Portal is a macOS menu bar utility for dragging frequently used files into browser upload targets without opening Finder every time.

When the user presses the global shortcut, the app opens a small HUD near the mouse pointer and shows files collected from preconfigured folders. Files can then be dragged directly from the HUD into apps such as Safari or Chrome.

## Current MVP

- macOS-native SwiftUI/AppKit menu bar app
- Global shortcut: `⌥⌘G`
- Configurable folder list with add, remove, and reordering
- Recursive file indexing across configured folders
- HUD positioned near the mouse pointer
- Drag-and-drop from HUD rows using file URLs
- Basic folder status reporting in Settings

## Project Layout

- `Sources/FilePortal`: app entrypoint, menu bar app, settings window, HUD panel integration
- `Sources/FilePortalKit`: models, folder persistence, file indexing, HUD positioning logic
- `Sources/FilePortalUI`: reusable HUD SwiftUI views and hosting controller
- `Sources/FilePortalChecks`: executable regression checks for core logic and HUD hosting behavior
- `script/build_and_run.sh`: build, bundle, and run helper for the app

## Requirements

- macOS 14 or later
- Xcode installed and selected as the active developer directory
- Swift 6.2 toolchain

If `xcodebuild` is not available, switch to Xcode first:

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -runFirstLaunch
```

## Run

Use the project helper script:

```bash
./script/build_and_run.sh
```

Verification run:

```bash
./script/build_and_run.sh --verify
```

## Checks

Core regression checks:

```bash
swift run FilePortalChecks
```

Build only:

```bash
swift build --product FilePortal
```

## Usage

1. Launch the app.
2. Open `Settings…` from the menu bar item.
3. Add one or more folders that contain files you often upload.
4. Press `⌥⌘G` to open the HUD near the mouse pointer.
5. Drag a file row from the HUD into a browser upload target.

## Notes

- The app currently assumes direct local execution or direct distribution, not Mac App Store sandboxing.
- Real-time file system watching is not included in the MVP.
- Search, preview, tagging, and pinned files are not included yet.
