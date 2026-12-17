## MODIFIED Requirements

### Requirement: Using photos from the panel
Thumbnails SHALL be draggable onto the spread editor, the spread strip and the background drop target. Double-clicking a thumbnail, or "Add to Current Spread" in its menu, SHALL add it to the selected spread (creating one when none is selected), skipping photos already there and never exceeding 14. On a thumbnail that is part of a multi-photo selection, these SHALL act on all selected photos. Its menu SHALL also offer Use as Background, Show in Finder and Remove from Album.

#### Scenario: Double-click to add
- **WHEN** the user double-clicks an unused thumbnail while a spread with 3 photos is selected
- **THEN** the photo is added to that spread, which now has 4 photos

#### Scenario: Double-click a selection
- **WHEN** 11 photos are selected and the user double-clicks one of them while an empty spread is selected
- **THEN** all 11 photos are added to that spread and stay selected

#### Scenario: Full spread
- **WHEN** the selected spread already holds 14 photos and the user double-clicks another photo
- **THEN** the photo is not added and "A spread can hold up to 14 photos." is shown

#### Scenario: Menu on a selection
- **WHEN** 4 photos are selected and the user right-clicks one of them
- **THEN** the menu offers "Add 4 Photos to Current Spread" and "Remove 4 Photos from Album"

