## Why

A user stretched a group of 11 photos (rows of 3, 4 and 4) to fill the spread, but a white strip stayed on the right: the group stopped before the spread edge. Group resize kept every gap fixed and scaled everything by one factor taken from the row with the most gaps, so a row with fewer gaps ran past the box and the resize was refused before it reached the edge.

Also, double-clicking a photo inside a library selection added only that photo, because the first click narrowed the selection.

## What Changes

- Group resize scales each row on its own: a photo counts the gaps before and after it in its row, and the rest of that row scales so the row still spans the whole box. Every row now ends at the box edge and gaps keep their width.
- A plain click on a photo inside a library multi-selection narrows the selection only after the double-click interval; a double-click adds the whole selection.

## Capabilities

### Modified Capabilities

- `spread-editing`: group resize with rows of different lengths.
- `photo-library`: double-click on a selection.

## Impact

`FrameEditing.axisMap`, `AlbumStore.clickLibraryPhoto` / `doubleClickLibraryPhoto`, `PhotoLibraryView`. Released as 0.6.1.
