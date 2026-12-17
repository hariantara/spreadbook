# Spreadbook

A native macOS album designer for photographers: import photos, auto-design spreads, adjust, and export print-ready files.

## Features

- Import photos or whole folders (JPEG, HEIC, PNG, TIFF, and RAW: CR2/CR3/NEF/ARW/RAF/DNG…), sorted by capture time
- **Auto Design**: lays out all unused photos into spreads; photos stay off the center fold
- **New Album** window: standard sizes (square, landscape, portrait in cm) or custom specs: DPI, units (in/cm/px), output size, first/last spread as single page, full spread layouts on/off, safe zone and trim (left/right, top/bottom, inside)
- **Saved presets** for your lab's specs, with import/export to share them
- **Album Info** panel, color profile (sRGB, Adobe RGB, Display P3) and units
- Up to 14 photos per spread
- Layout strip above the spread: **Match photo order**, **Rearrange photos**, and **My templates** (Save as Template)
- Hand tool (toolbar, or press H; V for the select tool): drag the page left/right to go to the next/previous spread, or drag to move around when zoomed in. Two-finger or three-finger trackpad swipes and the mouse scroll wheel also switch spreads
- The layout rows and the spread strip scroll sideways with a mouse wheel or any trackpad / Magic Mouse swipe
- Side panel sections (Album Info, Preferences, Spread, Photo, Spread Grid, Tips) can be minimized or expanded by clicking their title; remembered between launches
- Canvas zoom: double-click to zoom in on a spot (double-click again to fit), pinch, ⌘= / ⌘− / ⌘0, scroll to pan
- Spread background photo: drop a photo on "Drop here for background" (or right-click → Use as Spread Background); layouts then keep the other photos in a strip so the background shows
- Per-photo design: crop preview, scale, angle, opacity, border (width and color), corner radius, brightness, contrast, saturation / black & white (applied in the export too)
- Exact X / Y / W / H fields for the selected photo; alignment guides while dragging; rulers
- Neighbouring spreads shown at the sides; drop photos after the last spread to start a new one; Spread Grid overview
- Up to 60 layouts for each spread, click to apply (⌘L / ⇧⌘L to cycle)
- **Pages**: put photos on both pages, the left or right page only, or across the whole spread
- **Resize** with handles; photos next to it adjust and keep the same spacing (hold ⇧ to resize just one). ⌥-drag moves a frame. Edges snap to margins, the fold and other photos.
- Drag photos onto a frame to replace it, or onto empty space to add; drag inside a frame to choose the crop; drag a photo out of its frame onto another one to swap them; zoom slider
- Print-resolution warning (effective DPI) per photo
- Bins: each folder you drop or import becomes a bin in the Photos panel (e.g. "Ceremony 120", "Reception 85"); click a bin to see only its photos. Right-click to rename, show in Finder, or remove
- Export window: choose a folder; JPG (adjustable quality), TIFF, PNG, or one PDF with a page per spread; all spreads or a range like `1, 2, 5-7`; optionally split into single pages named by page number. Files are at the chosen DPI in the album's color profile with trim included (e.g. 12×12 in album → 7275×3675 px at 300 DPI)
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
- `Sources/FrameEditing.swift`: manual resize/move with linked edges and snapping
- `Sources/AlbumStore.swift`: app state, editing operations, undo, save/open, export
- `Sources/Exporter.swift`: full-resolution rendering, image and PDF writing
- `Sources/ExportView.swift`: the Export window
- `Sources/SpreadViews.swift`, `PhotoLibraryView.swift`, `InspectorView.swift`, `AlbumSettingsView.swift`: UI
