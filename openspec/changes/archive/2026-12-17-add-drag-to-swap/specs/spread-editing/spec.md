## ADDED Requirements

### Requirement: Drag a photo onto another to swap them
The app SHALL let the user swap two photos on the same spread by dragging one photo out of its frame and releasing it over another photo's frame.

#### Scenario: Swap two photos
- **WHEN** the user drags a photo out of its frame and releases it over another frame on the same spread
- **THEN** the two photos trade frames
- **AND** each photo keeps its own crop, zoom, angle, border and tone settings

#### Scenario: Crop is restored when the drag leaves the frame
- **WHEN** the user drags inside a photo, which moves the crop, and then moves the pointer out of the frame
- **THEN** the crop returns to where it was when the drag began

#### Scenario: Feedback while dragging
- **WHEN** a swap drag is in progress
- **THEN** a small preview of the photo follows the pointer
- **AND** the source frame is faded and the frame under the pointer is highlighted

#### Scenario: Frames stay in place
- **WHEN** the spread uses an automatic layout and the swap would make it choose a different arrangement
- **THEN** the frames stay where they were and only the photos move
- **AND** the spread is shown as "Custom (edited)"

#### Scenario: Cancel
- **WHEN** the user releases the photo over empty space or back over its own frame
- **THEN** nothing changes

#### Scenario: Undo
- **WHEN** the user presses ⌘Z after a swap
- **THEN** the spread returns to how it was before the drag, in one step

### Requirement: Resize handles respond only on the handles
The app SHALL limit each resize handle of the selected photo to the handle itself, so clicks and drags elsewhere on the spread go to whatever is under the pointer.

#### Scenario: Drag another photo while one is selected
- **WHEN** a photo is selected and the user drags inside a different photo
- **THEN** the other photo's crop moves and the selected photo is not resized

#### Scenario: Click empty space while a photo is selected
- **WHEN** a photo is selected and the user clicks empty space on the spread
- **THEN** the photo is deselected
