## Why

A user's video showed the workflow they want: select several photos on a spread and stretch them together by dragging the edges of the group until they fill the page, with the photos keeping their arrangement and gaps. Separately, people who installed the DMG have no way to get new versions except downloading again; the maintainer wants over-the-air updates.

## What Changes

- Select several photos on a spread (⌘/⇧-click, ⌘A, box on empty canvas); one box with eight handles resizes them together, keeping the gaps; ⌥-drag moves the group; Delete removes them.
- Sparkle 2 updater: Spreadbook → Check for Updates…, optional daily checks, signed updates from `appcast.xml` on the latest GitHub release. `scripts/make-appcast.sh` writes and signs the feed.
- Fix: with Fill the whole spread on, single-photo resizing now treats the gap as zero, so neighbours follow.

## Capabilities

### New Capabilities

- `app-updates`: checking for, verifying and installing new versions.

### Modified Capabilities

- `spread-editing`: group selection, group resize and move, Delete on several photos.

## Impact

`FrameEditing` (group resize/move), `AlbumStore` (spread selection), `SpreadViews` (group box, handles, box selection), `InspectorView`, new `Updater.swift`, `project.yml` (Sparkle package, SUFeedURL, SUPublicEDKey, entitlement), new `scripts/make-appcast.sh`. The app now makes network requests to GitHub for update checks.
