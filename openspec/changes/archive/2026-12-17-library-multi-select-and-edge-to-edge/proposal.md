## Why

User feedback asked for four things: select several photos and put them on a spread together; press Delete to remove the selected photo; select photos by dragging a box; and a setting that fills the spread with photos, leaving no white space.

## What Changes

- Photos panel selection: click, ⌘-click, ⇧-click, ⌘A, box drag on empty space, Escape or a click on empty space to clear.
- Dragging a selected photo drags the whole selection; every drop target takes the group. The strip's "+" now accepts drops too.
- Delete works from the keyboard everywhere: on the library selection (remove from album) or on the selected spread photo (remove from spread), depending on where the user last clicked. Fixes Delete doing nothing while the Photo section is collapsed.
- New "Fill the whole spread" setting (edge to edge): no safe zone, no gaps, fill-only layouts.
- Dropping more than 14 photos for a new spread now says so instead of silently dropping the rest.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `photo-library`: library selection, box selection, multi-photo drag, Delete on the library.
- `spread-editing`: Delete key no longer depends on the Photo section being open.
- `album-setup`: Fill the whole spread setting.
- `spread-layouts`: the strip's + accepts dropped photos; message when over 14.

## Impact

`AlbumStore` (selection state, key monitor, batch remove), `PhotoLibraryView`, `SpreadViews` (drop handlers, strip +), `LayoutEngine` (fill mode), `Models` (`fillSpread`, `PhotoDrag`), `InspectorView`, `AlbumSettingsView`, `SpreadbookApp` (Deselect). Album files gain an optional `fillSpread` key; older files open with it off.
