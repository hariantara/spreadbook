## Group resize

The group's new box comes from dragging its edges (snapped like single frames). Along each axis every photo counts the gaps on the path to its left (or top) edge: a frame directly after another frame across the album's gap adds one. Those gaps keep their width and everything else scales by one factor `f = (newExtent − gaps) / (oldExtent − gaps)`, so every photo scales by `f` and the arrangement is kept. Frames placed by hand at other distances scale with the content. Frames that would end up under 0.5 in or off the spread stop the drag.

## Selection

`spreadSelection` holds every selected placement; `selectedPlacementID` stays the main one for the Photo panel. Setting the main one to a photo outside the set resets the set, so all existing code paths keep their meaning.

## Sparkle

- Sparkle 2.11 via Swift Package Manager; `SPUStandardUpdaterController` wrapped in an `Updater` object, menu item after About.
- Feed: `https://github.com/hariantara/spreadbook/releases/latest/download/appcast.xml`, so each release only needs its own appcast attached; nothing is committed per release.
- The app is ad-hoc signed and Sparkle.framework keeps its developer's signature, so the hardened runtime needs `com.apple.security.cs.disable-library-validation` to load it.
- EdDSA key created with `generate_keys` and kept in the maintainer's login Keychain; it must be backed up.
- Sparkle's default asks the user before automatic checks (no check on first launch), which fits an offline-first app.
- Debug builds don't start the updater unless `SPREADBOOK_FEED_URL` is set.

## Verification

- Group: box selection of 3 and of 2 photos; dragging top, bottom and right handles resized both photos with the gap unchanged and snapping to the safe zone; Delete removed both; one Undo restored them.
- Update: a Release build 0.6.0 (test bundle ID) offered a local 0.6.1 from a signed appcast, downloaded it, replaced itself in place and relaunched as 0.6.1 build 14, with no quarantine attribute.
