## Decisions

- **Selection lives in the store**, with the bin and Unused filter, so ⇧-click ranges and ⌘A use exactly what the panel shows.
- **Multi-photo drag payload is one string of UUIDs, one per line.** All drop handlers parse it with `PhotoDrag.ids(from:)`, so a single photo drag is unchanged and old single-UUID payloads still work.
- **Taps during a drag are ignored.** SwiftUI reports the simultaneous tap as a drag starts; if the mouse button is still down it is not a click, so the selection is kept.
- **Modifier keys come from the click event** (`NSApp.currentEvent`), not the live keyboard state.
- **Keyboard: a local key monitor** handles Delete / Forward Delete and ⌘A, routed by `keyboardArea` (where the user last clicked). It ignores text fields, sheets and modal windows. The old Delete shortcut on the inspector button was removed, which is why Delete failed when that section was collapsed.
- **Escape goes through Album → Deselect**, which now clears the library selection or the spread photo, so menu shortcut handling stays in one place.
- **Edge to edge in the layout engine:** margins and gap are zero and only the "fill" blend is generated. The exporter already extends frames that touch the spread edge over the trim. On an Auto spread with one photo, one-page layouts are skipped so the photo fills both pages. Crossing the fold still follows `avoidGutter`.

## Verification (Debug build)

Box selection of 6 photos; ⌘-click selection of 3; drag of 3 onto the strip + made a 3-photo spread with the selection kept; drag of 1 onto a spread; Delete on a spread photo; ⌘A in a bin; Delete in the library then ⌘Z; Album → Deselect clears the library selection; Fill the whole spread on 2 photos and on Auto Design of 12 photos left no white space.
