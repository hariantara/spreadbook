# Spreadbook

A native macOS album designer for photographers: import photos, auto-design spreads, adjust, and export print-ready files.

## Features (v0.1)

- Import photos or whole folders (JPEG, HEIC, PNG, TIFF, and RAW: CR2/CR3/NEF/ARW/RAF/DNG…), sorted by capture time
- **Auto Design**: lays out all unused photos into spreads; photos stay off the center fold
- Up to 12 layout options per spread (⌘L / ⇧⌘L to cycle)
- Drag photos onto a frame to replace it, or onto empty space to add; drag inside a frame to choose the crop; zoom slider
- Print-resolution warning (effective DPI) per photo
- Export: one sRGB JPEG per spread at the chosen DPI with bleed (e.g. 12×12 in album → 7275×3675 px at 300 DPI)
- Save/Open `.spreadbook` projects, undo/redo, autosave restore
- Runs fully offline, no server

## Build the DMG

Requires Xcode and `xcodegen` (`brew install xcodegen`).

```bash
./scripts/build-dmg.sh                     # → dist/Spreadbook-<version>.dmg (ad-hoc signed)
```

Signed and notarized (no Gatekeeper warning for other people):

```bash
xcrun notarytool store-credentials spreadbook --apple-id <apple-id> --team-id <TEAMID>   # once
SIGN_IDENTITY="Developer ID Application: <Name> (<TEAMID>)" NOTARY_PROFILE=spreadbook ./scripts/build-dmg.sh
```

## Installing an unsigned build (for testers)

1. Open the DMG and drag **Spreadbook** into **Applications**.
2. Open it. macOS will say it can't verify the developer; click **Done**.
3. Go to **System Settings → Privacy & Security**, scroll down, and click **Open Anyway** next to Spreadbook.

Or, in Terminal: `xattr -dr com.apple.quarantine /Applications/Spreadbook.app`

## Code map

- `Sources/LayoutEngine.swift`: automatic layout (guillotine splits, crop/whitespace scoring)
- `Sources/AlbumStore.swift`: app state, editing operations, undo, save/open, export
- `Sources/Exporter.swift`: full-resolution rendering
- `Sources/SpreadViews.swift`, `PhotoLibraryView.swift`, `InspectorView.swift`, `AlbumSettingsView.swift`: UI
