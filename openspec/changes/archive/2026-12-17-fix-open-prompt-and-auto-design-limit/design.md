## Context

`AlbumStore.open(_:)` replaces the project and clears undo. `AlbumStore.autoDesign()` sizes spreads from a repeating pattern, then adds one photo when a single photo would be left over, without checking `Spread.maxPhotos`.

## Decisions

- **Prompt after the file is picked.** The prompt appears only once the user has chosen a file in the Open panel, so cancelling the panel never shows it. This matches how macOS apps that replace their single document behave.
- **Save button uses the normal Save.** For an album with no file it shows the Save panel. If that is cancelled or the save fails, the album is still edited, so opening stops.
- **Skip the prompt for an empty album.** An album with no photos and no spreads has nothing to lose.
- **Take one fewer, not one more.** When the spread is already at 14, it takes 13 and leaves 2 for the last spread. That keeps both rules: no lone photo, never over 14.
- **Debug test hook.** The system Open panel runs in another process and can't be driven by UI tests, so `SPREADBOOK_TEST_OPEN` runs the same confirm-then-open path on launch (Debug builds only).

## Verification

- A simulation of every setting from 1 to 14 and every photo count from 1 to 300 found 22 spreads over 14 photos with the old code, and none with the new code. No lone last photo in either.
- In the Debug app: Cancel kept the edited album; Don't Save opened the other album.
