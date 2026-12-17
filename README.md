# Spreadbook

A native macOS album designer for photographers: import photos, auto-design spreads, adjust, and export print-ready files.

![Spreadbook: photo library with bins on the left, the spread editor with layout choices in the middle, album and spread settings on the right](docs/screenshots/main.png)

**[Download the latest version](https://github.com/hariantara/spreadbook/releases/latest)** (macOS 14 or later, Apple Silicon and Intel). See [Installing an unsigned build](#installing-an-unsigned-build-for-testers) for the first launch.

## Screenshots

**Resize several photos together.** Select photos on a spread (⌘-click, ⌘A, or drag a box on empty space) and one box with handles appears around them.

![Two photos selected on the right page with one box and handles around them](docs/screenshots/group-select.png)

Drag a handle and the whole group stretches; the gap between the photos stays the same. Here the two photos were stretched up and down to the safe zone.

![The same two photos stretched to the full page height with the gap unchanged](docs/screenshots/group-resize.png)

**Select several photos in the library** with ⌘-click, ⇧-click, ⌘A or by dragging a box, then drag them onto a spread together.

![Four photos selected in the Photos panel with a blue outline](docs/screenshots/library-select.png)

**Drag a photo onto another to swap them.** A preview follows the pointer and the frame it will swap with is highlighted.

![Dragging a photo onto another frame on the spread to swap them](docs/screenshots/drag-to-swap.png)

**Design each photo.** Resize with handles, set the exact position and size, and adjust scale, angle, opacity, border, corner radius and tone.

![A selected photo with resize handles and the Photo panel with design and tone controls](docs/screenshots/photo-design.png)

**Start a new album** from standard sizes, or enter your lab's exact specs in the Custom tab and save them as a preset.

![The New Album window with square, landscape and portrait formats](docs/screenshots/new-album.png)

**Export for print** as JPG, TIFF, PNG or one PDF, for all spreads or a range, optionally split into single pages.

![The Export window with format, quality and spread range](docs/screenshots/export.png)

## Features

- Import photos or whole folders (JPEG, HEIC/HEIF, PNG, TIFF, WebP, and RAW: CR2, CR3, NEF, NRW, ARW, RAF, ORF, RW2, PEF, SRW, DNG), sorted by capture time
- **Auto Design**: lays out all unused photos into spreads; photos stay off the center fold
- **New Album** window: standard sizes (square, landscape, portrait in cm) or custom specs: DPI, units (in/cm/px), output size, first/last spread as single page, full spread layouts on/off, safe zone and trim (left/right, top/bottom, inside)
- **Saved presets** for your lab's specs, with import/export to share them
- **Album Info** panel, color profile (sRGB, Adobe RGB, Display P3) and units
- Up to 14 photos per spread
- **Select several photos** in the Photos panel: ⌘-click, ⇧-click, ⌘A, or drag a box across them. Drag the selection onto a spread (or the **+** in the spread strip) to add them all at once; press Delete to remove them from the album
- **Resize several photos together**: ⌘-click photos on the spread, press ⌘A, or drag a box on empty space; then drag the handles on the box around them. The photos grow or shrink together while the gaps between them stay the same (⇧ on a corner keeps proportions); ⌥-drag moves the group; Delete removes them
- **Fill the whole spread** (Album Preferences): edge-to-edge layouts with no margins or gaps, photos cropped to fill and run over the trim
- Layout strip above the spread: **Match photo order**, **Rearrange photos**, and **My templates** (Save as Template)
- Hand tool (toolbar, or press H; V for the select tool): drag the page left/right to go to the next/previous spread, or drag to move around when zoomed in. Two-finger or three-finger trackpad swipes and the mouse scroll wheel also switch spreads
- The layout rows and the spread strip scroll sideways with a mouse wheel or any trackpad / Magic Mouse swipe
- Side panel sections (Album Info, Preferences, Spread, Photo, Spread Grid, Tips) can be minimized or expanded by clicking their title; remembered between launches
- Canvas zoom: double-click to zoom in on a spot (double-click again to fit), pinch, ⌘= / ⌘− / ⌘0, scroll to pan
- Spread background photo: drop a photo on "Drop here for background" (or right-click → Use as Spread Background); layouts then keep the other photos in a strip so the background shows
- Per-photo design: crop preview, scale, angle, opacity, border (width and color), corner radius, brightness, contrast, saturation / black & white (applied in the export too)
- Exact X / Y / W / H fields for the selected photo; alignment guides while dragging; rulers
- Neighbouring spreads shown at the sides; drop photos after the last spread to start a new one; Spread Grid overview
- Up to 60 layouts for each spread (40 when it has a background photo), click to apply (⌘L / ⇧⌘L to cycle)
- **Pages**: Auto (the default), both pages, the left or right page only, or across the whole spread
- **Resize** with handles; photos next to it adjust and keep the same spacing (hold ⇧ to resize just one). ⌥-drag moves a frame. Edges snap to margins, the fold and other photos.
- Drag photos onto a frame to replace it, or onto empty space to add; drag inside a frame to choose the crop; drag a photo out of its frame onto another one to swap them; Delete removes the selected photo; zoom slider
- Print-resolution warning (effective DPI) per photo
- Bins: each folder you drop or import becomes a bin in the Photos panel (e.g. "Ceremony 120", "Reception 85"); click a bin to see only its photos. Right-click to rename, show in Finder, or remove
- Export window: choose a folder; JPG (adjustable quality), TIFF, PNG, or one PDF with a page per spread; all spreads or a range like `1, 2, 5-7`; optionally split into single pages named by page number. Files are at the chosen DPI in the album's color profile with trim included (e.g. 12×12 in album → 7275×3675 px at 300 DPI)
- Save/Open `.spreadbook` projects, undo/redo, autosave restore
- **Automatic updates** (Sparkle): Spreadbook checks GitHub for new versions (Spreadbook → Check for Updates…, or automatically once a day if you allow it) and installs them with one click. Updates are signed, so only real Spreadbook releases are installed
- Runs offline, no server or account; the only network use is the update check

## Specifications

What the app does is written down as behaviour specs with [OpenSpec](https://github.com/Fission-AI/OpenSpec), in [`openspec/specs/`](openspec/specs/):

| Spec | Covers |
|---|---|
| [photo-library](openspec/specs/photo-library/spec.md) | Importing photos and folders, the Photos panel, bins |
| [album-setup](openspec/specs/album-setup/spec.md) | New Album, album settings, presets, color profile and units |
| [auto-design](openspec/specs/auto-design/spec.md) | Laying out unused photos into spreads automatically |
| [spread-layouts](openspec/specs/spread-layouts/spec.md) | Layout choices, templates, Pages setting, managing spreads |
| [spread-editing](openspec/specs/spread-editing/spec.md) | Adding, replacing, swapping, moving and resizing photos; backgrounds |
| [photo-design](openspec/specs/photo-design/spec.md) | Crop, scale, angle, border, tone and print-resolution warnings |
| [canvas-navigation](openspec/specs/canvas-navigation/spec.md) | Zoom, hand tool, switching spreads, rulers and guides |
| [export](openspec/specs/export/spec.md) | Export formats, ranges, single pages, file names and pixel sizes |
| [project-files](openspec/specs/project-files/spec.md) | Saving, opening, autosave and undo |
| [app-updates](openspec/specs/app-updates/spec.md) | Checking for and installing new versions (Sparkle) |
| [release-process](openspec/specs/release-process/spec.md) | Versioning, DMG, signed update feed and the signing key |

Finished changes are kept in [`openspec/changes/archive/`](openspec/changes/archive/). To plan a new change, run `/opsx:propose "<idea>"` in Claude Code, or `openspec new change <name>`; check specs with `openspec validate --all --strict`.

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

## Publishing a release

See [docs/releasing.md](docs/releasing.md): version bump, DMG, the signed update feed (`appcast.xml`), the signing key and how to back it up, and testing an update locally. Every version is listed in [CHANGELOG.md](CHANGELOG.md).

## Installing an unsigned build (for testers)

1. Open the DMG and drag **Spreadbook** into **Applications**.
2. Open it. macOS will say it can't verify the developer; click **Done**.
3. Go to **System Settings → Privacy & Security**, scroll down, and click **Open Anyway** next to Spreadbook.

Or, in Terminal: `xattr -dr com.apple.quarantine /Applications/Spreadbook.app`

## Code map

- `Sources/LayoutEngine.swift`: automatic layout (guillotine splits, crop/whitespace scoring)
- `Sources/FrameEditing.swift`: manual resize/move with linked edges and snapping; group resize that keeps gaps
- `Sources/Updater.swift`: Sparkle updater and the Check for Updates… menu item
- `scripts/make-appcast.sh`: signed Sparkle update feed for a release
- `Sources/AlbumStore.swift`: app state, editing operations, undo, save/open, export
- `Sources/Exporter.swift`: full-resolution rendering, image and PDF writing
- `Sources/ExportView.swift`: the Export window
- `Sources/SpreadViews.swift`, `PhotoLibraryView.swift`, `InspectorView.swift`, `AlbumSettingsView.swift`: UI
- `openspec/`: behaviour specs and the history of changes
- `docs/screenshots/`: images used in this README
