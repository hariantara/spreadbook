## Why

Users wanted to switch the positions of two photos on a page by dragging one onto the other. Before v0.5.2 the only way was the "Swap with Previous / Next" menu items, which step through the photo order and often regenerate the whole layout.

## What Changes

- Dragging a photo out of its own frame turns the crop drag into a swap drag. The crop goes back to where it was.
- While swapping, a small preview of the photo follows the pointer, the source frame fades and the frame under the pointer is highlighted.
- Releasing over another frame on the same spread swaps the two photos. Each keeps its own crop and style, and the frames stay where they are, even under an automatic layout.
- Releasing anywhere else cancels. One undo reverses a swap.
- Fix: the selected photo's resize handles caught clicks and drags anywhere on the spread. They now respond only on the handles.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `spread-editing`: adds drag-to-swap and limits the resize handles' hit area.

## Impact

- `Sources/SpreadViews.swift`: swap mode on the photo drag, preview and target highlight on the spread, resize handle hit area.
- `Sources/AlbumStore.swift`: swap two photos by position, keeping the frames in place.
- `Sources/Models.swift`: state for a swap in progress.
- Released as v0.5.2.
