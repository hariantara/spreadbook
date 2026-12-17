## ADDED Requirements

### Requirement: Selecting several photos on a spread
On the spread, ⌘-click or ⇧-click SHALL add a photo to the selection or take it out, ⌘A SHALL select every framed photo on the spread, and dragging across empty canvas SHALL draw a box and select the photos it touches (⌘ or ⇧ adds to the selection). Each selected photo SHALL show an accent border and the side panel SHALL say how many are selected. The background photo SHALL never be part of a group.

#### Scenario: Command-click two photos
- **WHEN** the user clicks photo 1 and ⌘-clicks photo 3
- **THEN** photos 1 and 3 are selected and a dashed box with handles surrounds them

#### Scenario: Box on empty canvas
- **WHEN** the user drags from empty space on the right page across its two photos
- **THEN** those two photos are selected

#### Scenario: Plain click
- **WHEN** several photos are selected and the user clicks one without ⌘ or ⇧
- **THEN** only that photo is selected

### Requirement: Resize a group of photos together
When several photos are selected, the box around them SHALL have eight handles. Dragging a handle SHALL resize the whole group: every photo SHALL grow or shrink by the same factor while the gaps between them keep their width, so the arrangement stays the same. Box edges SHALL snap to the safe zone, the fold, the spread edges and other photos, and SHALL stay on the spread. Holding ⇧ on a corner SHALL keep the group's proportions. Each resize SHALL be one undo step.

#### Scenario: Stretch to fill the page
- **WHEN** two side-by-side photos with a 0.15 in gap are selected and the user drags the top handle up to the safe zone
- **THEN** both photos get taller by the same amount and the gap between them is still 0.15 in

#### Scenario: Too small
- **WHEN** the user drags a handle so far that a photo would be under 0.5 in
- **THEN** the group stops at its last valid size

### Requirement: Move a group with ⌥-drag
When several photos are selected, ⌥-dragging any of them SHALL move the whole group together, snapping the box around them and keeping it on the spread, as one undo step.

#### Scenario: Move the group
- **WHEN** three photos are selected and the user ⌥-drags one of them 2 in to the right
- **THEN** all three move 2 in to the right and keep their spacing

## MODIFIED Requirements

### Requirement: Delete key removes the selected photo
When a photo on the spread is selected and the user last clicked on the spread (not in the Photos panel), Delete or Forward Delete SHALL remove it from its spread, or remove the background when the background is selected. When several photos are selected, Delete SHALL remove all of them as one undo step. This SHALL work whether or not the Photo section of the side panel is open, and SHALL NOT act while the user is typing in a text field or a sheet is open.

#### Scenario: Delete a framed photo
- **WHEN** a framed photo is selected and the user presses Delete
- **THEN** the photo is removed from the spread and nothing is selected

#### Scenario: Delete the background
- **WHEN** the background photo is selected and the user presses Delete
- **THEN** the spread's background is removed

#### Scenario: Delete several
- **WHEN** two photos are selected on the spread and the user presses Delete
- **THEN** both are removed and one ⌘Z brings both back

#### Scenario: Photo section collapsed
- **WHEN** the Photo section of the side panel is collapsed, a photo is selected and the user presses Delete
- **THEN** the photo is removed from the spread

#### Scenario: Typing in a field
- **WHEN** the user is editing a number in a field and presses Delete
- **THEN** a character is deleted and no photo is removed

