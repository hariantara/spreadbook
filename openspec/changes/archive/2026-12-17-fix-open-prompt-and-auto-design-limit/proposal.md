## Why

Two bugs could cost a user real work. File → Open Album replaced an edited album without asking to save it, and cleared undo, so the work was gone. Auto Design could put 15 photos on one spread when "photos per spread" was 13 or 14, which breaks the 14-photo limit that layouts are built for.

## What Changes

- Open Album asks "Do you want to save the changes?" (Save, Don't Save, Cancel) when the current album has unsaved changes.
- Auto Design never makes a spread of more than 14 photos. When adding the last lone photo would go over 14, it puts one fewer on that spread so the last spread holds two.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `project-files`: Open an album now prompts to save unsaved changes.
- `auto-design`: the no-lone-photo rule respects the 14-photo limit.

## Impact

- `Sources/AlbumStore.swift`: `openWithPanel`, new `openAfterConfirming` and `confirmDiscardChanges`, `autoDesign`, and a Debug-only `SPREADBOOK_TEST_OPEN` launch hook.
