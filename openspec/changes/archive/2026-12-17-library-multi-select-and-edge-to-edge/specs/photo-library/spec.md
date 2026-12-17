## ADDED Requirements

### Requirement: Selecting photos in the library
The Photos panel SHALL let the user select several photos: a click selects only that photo, ⌘-click adds or removes one, ⇧-click selects the shown photos between the last clicked one and this one, and ⌘A selects every photo currently shown. Selected thumbnails SHALL show an accent border. Clicking empty space or pressing Escape (Album → Deselect) SHALL clear the selection.

#### Scenario: Command-click
- **WHEN** the user clicks photo A, then ⌘-clicks photos B and C
- **THEN** A, B and C are selected

#### Scenario: Shift-click range
- **WHEN** the user clicks the 2nd photo and ⇧-clicks the 6th
- **THEN** photos 2 to 6 are selected

#### Scenario: Clear the selection
- **WHEN** photos are selected and the user clicks empty space in the panel or presses Escape
- **THEN** nothing is selected

#### Scenario: Opening another album
- **WHEN** photos are selected and the user opens another album or starts a new one
- **THEN** the selection is cleared and all bins are shown

#### Scenario: Select all in a bin
- **WHEN** the "Coast" bin is shown and the user clicks a photo, then presses ⌘A
- **THEN** every photo in "Coast" is selected and photos in other bins are not

### Requirement: Box selection in the library
Dragging across empty space in the Photos panel SHALL draw a selection box and select every thumbnail it touches, updating as the box changes. A plain drag SHALL replace the selection; a drag started with ⌘ or ⇧ held SHALL add to it.

#### Scenario: Drag a box
- **WHEN** the user drags from below the last thumbnail up over six thumbnails
- **THEN** those six photos are selected

### Requirement: Dragging several photos
Dragging a selected thumbnail while several photos are selected SHALL drag all selected photos, in library order, with a count badge on the drag image; starting the drag SHALL keep the selection. Dragging a photo that is not selected SHALL drag only that photo. Any drop target that accepts photos SHALL accept the whole group.

#### Scenario: Drop a selection on a spread
- **WHEN** 3 photos are selected and the user drags them onto a spread
- **THEN** all 3 are added to that spread and its layout is rebuilt

### Requirement: Delete removes selected library photos
When the user last clicked in the Photos panel and photos are selected there, Delete (or Forward Delete) SHALL remove all selected photos from the album and from every spread as one undoable step, without touching files on disk. When several are removed the app SHALL show "Removed N photos from the album."

#### Scenario: Delete a selection
- **WHEN** 3 photos are selected in the library and the user presses Delete
- **THEN** the 3 photos leave the album and all spreads
- **AND** one ⌘Z brings all 3 back

## MODIFIED Requirements

### Requirement: Using photos from the panel
Thumbnails SHALL be draggable onto the spread editor, the spread strip and the background drop target. Double-clicking a thumbnail, or "Add to Current Spread" in its menu, SHALL add it to the selected spread (creating one when none is selected), skipping photos already there and never exceeding 14. On a thumbnail that is part of a multi-photo selection, these SHALL act on all selected photos. Its menu SHALL also offer Use as Background, Show in Finder and Remove from Album.

#### Scenario: Double-click to add
- **WHEN** the user double-clicks an unused thumbnail while a spread with 3 photos is selected
- **THEN** the photo is added to that spread, which now has 4 photos

#### Scenario: Full spread
- **WHEN** the selected spread already holds 14 photos and the user double-clicks another photo
- **THEN** the photo is not added and "A spread can hold up to 14 photos." is shown

#### Scenario: Menu on a selection
- **WHEN** 4 photos are selected and the user right-clicks one of them
- **THEN** the menu offers "Add 4 Photos to Current Spread" and "Remove 4 Photos from Album"

