# spread-editing Specification

## Purpose
Placing and arranging photos on a spread: adding them from the photo library, choosing a background photo, selecting, resizing and moving frames, swapping and moving photos between frames and spreads, and removing them.

## Requirements
### Requirement: Drop photos from the library onto a spread
The app SHALL let the user drag one or more photos from the photo library onto the current spread, and SHALL add each dropped photo in a new frame when it is dropped on empty space on the spread (or on the spread's background photo). Photos already on that spread (in a frame or as its background) SHALL be skipped. Adding photos SHALL return the spread to its first automatic layout and discard any hand-edited frames.

#### Scenario: Drop on empty space
- **WHEN** the user drags two photos that are not yet on the spread onto an empty area of the spread
- **THEN** both photos are added to the spread in new frames
- **AND** the spread is laid out again with its first matching automatic layout

#### Scenario: Photo already on the spread
- **WHEN** the user drops a photo that is already in a frame on that spread, or is that spread's background, onto empty space
- **THEN** that photo is not added a second time

#### Scenario: Drop on the background photo
- **WHEN** the spread has a background photo and the user drops photos onto an area showing only the background
- **THEN** the photos are added in frames on top of the background

#### Scenario: Double-click in the library
- **WHEN** the user double-clicks a photo in the library, or chooses Add to Current Spread from its context menu
- **THEN** the photo is added to the current spread
- **AND** if there is no spread yet, an empty spread is created first

### Requirement: 14-photo limit per spread
The app MUST NOT place more than 14 photos in frames on one spread. When a drop would exceed the limit, the app SHALL add only as many photos as still fit and SHALL show the status message "A spread can hold up to 14 photos."

#### Scenario: Dropping more photos than fit
- **WHEN** a spread already holds 12 photos and the user drops 4 new photos on it
- **THEN** the first 2 dropped photos are added
- **AND** the message "A spread can hold up to 14 photos." is shown

#### Scenario: Full spread
- **WHEN** a spread already holds 14 photos and the user drops another photo on empty space
- **THEN** nothing is added and the limit message is shown

### Requirement: Replace the photo in a frame by dropping
The app SHALL replace the photo in a frame with a photo dragged from the library and dropped onto that frame, using only the first photo when several are dropped, and SHALL show the new photo with a default crop and default design. If the dropped photo is already in another frame on the same spread, the two photos SHALL swap.

#### Scenario: Replace with a new photo
- **WHEN** the user drops a library photo onto a frame on the spread
- **THEN** that frame shows the dropped photo, centred, with default scale, angle, opacity, border, corner radius and tone
- **AND** the photo previously in the frame is no longer on the spread

#### Scenario: Replace with a photo already on the spread
- **WHEN** the user drops photo B from the library onto the frame holding photo A, and photo B is already in another frame on the same spread
- **THEN** the target frame shows photo B and the frame that held photo B now shows photo A, centred
- **AND** that other frame keeps its scale, angle, opacity, border, corner radius and tone settings

#### Scenario: Several photos dropped on a frame
- **WHEN** the user drops three library photos onto one frame
- **THEN** only the first of them replaces the photo in that frame

#### Scenario: Highlight while dragging over a frame
- **WHEN** the user drags a library photo over a frame
- **THEN** the frame is outlined in the accent color until the drag leaves it or is dropped

### Requirement: Start a new spread by dropping after the last spread
When the last spread is shown and the canvas is at fit zoom, the app SHALL show a dashed placeholder labelled "Drop photos here for a new spread" to the right of it. Dropping photos on the placeholder SHALL create a new spread after the last one holding those photos (at most the first 14) and select it. Clicking the placeholder SHALL add an empty spread.

#### Scenario: Drop on the new-spread placeholder
- **WHEN** the user drops three photos onto the placeholder after the last spread
- **THEN** a new spread with those three photos is added at the end of the album
- **AND** the new spread becomes the current spread

#### Scenario: Click the placeholder
- **WHEN** the user clicks the placeholder
- **THEN** a new empty spread is added and selected

#### Scenario: Placeholder hidden when zoomed in
- **WHEN** the canvas is zoomed in beyond fit
- **THEN** the placeholder is not shown

### Requirement: Drop photos onto spread strip thumbnails
The app SHALL accept photos dropped onto any spread thumbnail in the spread strip at the bottom, outlining the thumbnail in the accent color while the drag is over it, and SHALL add the photos to that spread with the same rules as dropping on empty space (skip duplicates, 14-photo limit).

#### Scenario: Add to another spread via the strip
- **WHEN** the user drops a photo onto the thumbnail of spread 5 while spread 2 is shown
- **THEN** the photo is added to spread 5
- **AND** spread 2 remains the current spread

### Requirement: Spread background photo
The app SHALL let each spread have one background photo that fills the whole spread behind the framed photos, set by dropping a photo on the "Drop here for background" well at the bottom-left of the editor or with Use as Spread Background (framed photo context menu or Photo panel). Setting a background SHALL replace any earlier one, take the photo out of its frame if it was framed on that spread, reset the spread to its first automatic layout, and select the background.

#### Scenario: Drop on the background well
- **WHEN** the user drops a library photo on "Drop here for background"
- **THEN** that photo fills the whole spread behind the other photos and is selected
- **AND** the well now reads "Drop to change background" with a remove button

#### Scenario: Use a framed photo as background
- **WHEN** the user right-clicks a framed photo and chooses Use as Spread Background
- **THEN** the photo leaves its frame and becomes the spread's background
- **AND** the remaining photos are laid out again with the first automatic layout, which keeps them in a strip so the background shows

#### Scenario: Replace an existing background
- **WHEN** the spread already has a background and the user drops another photo on the well
- **THEN** the new photo becomes the background and the earlier background photo is no longer on the spread

### Requirement: Removing the spread background
The app SHALL remove a spread's background photo, and lay the spread out again with its first automatic layout, when the user clicks the remove button on the background well, chooses Remove Background from the background's context menu or the Photo panel, or presses Delete while the background is selected.

#### Scenario: Remove the background
- **WHEN** the user clicks the remove button on the well, or chooses Remove Background from the background's context menu
- **THEN** the spread has no background and is laid out again with its first automatic layout

#### Scenario: Background context menu
- **WHEN** the user right-clicks the background photo
- **THEN** the menu offers only Reset Crop and Remove Background

### Requirement: Selecting a photo
The app SHALL select a photo when the user clicks it or starts dragging it, showing a 3-point accent outline around it and eight square resize handles at its corners and edge midpoints (framed photos only). The app SHALL clear the selection when the user clicks empty space on the spread or around it, presses Escape, or switches to another spread.

#### Scenario: Click to select
- **WHEN** the user clicks a framed photo
- **THEN** it is outlined and shows resize handles
- **AND** the Photo panel shows its settings

#### Scenario: Deselect
- **WHEN** a photo is selected and the user presses Escape or clicks an empty area
- **THEN** no photo is selected and the handles disappear

### Requirement: Resize frames with handles and linked neighbours
The app SHALL let the user resize the selected frame by dragging any of its eight handles, and by default SHALL move the neighbouring frames on the same page that face the dragged edge across the gap, so the spacing stays the same. Holding ⇧ (Shift) SHALL resize only the selected frame. A resize that would make any frame smaller than 0.5 inch or push it off the spread SHALL not be applied. Only the handles themselves SHALL respond to resize drags.

#### Scenario: Edge and corner handles
- **WHEN** the user drags the handle in the middle of a frame's top edge
- **THEN** only the frame's height changes
- **AND** dragging a corner handle changes both width and height

#### Scenario: Linked resize
- **WHEN** two photos sit side by side with the standard gap and the user drags the right edge handle of the left photo to the right
- **THEN** the left photo grows, the right photo's left edge moves by the same amount and the gap between them stays the same
- **AND** other photos whose edge lines up with the dragged edge on that page follow it too

#### Scenario: Frame across the fold
- **WHEN** the selected frame runs across the center fold and the user drags one of its handles
- **THEN** neighbouring frames on both pages can move with the dragged edge

#### Scenario: Shift resizes only one
- **WHEN** the user holds ⇧ while dragging a handle
- **THEN** only the selected frame changes size

#### Scenario: Too small or off the spread
- **WHEN** a drag would make a frame narrower than 0.5 inch or move an edge past the spread's edge
- **THEN** the frames keep their last valid size

#### Scenario: Handles only respond on the handles
- **WHEN** a photo is selected and the user drags inside another photo or on empty space away from the handles
- **THEN** the selected frame is not resized and the drag acts on what is under the pointer

### Requirement: Move a frame with ⌥-drag
The app SHALL move a frame when the user holds ⌥ (Option) as the drag starts on it, keeping its size, keeping it fully inside the spread, and snapping it so that any edge lands on a nearby guide line. A plain drag without ⌥ SHALL crop the photo instead (see photo-design). The background photo SHALL not be movable this way.

#### Scenario: Option-drag
- **WHEN** the user holds ⌥ and drags a photo
- **THEN** the frame follows the pointer and the other frames stay where they are

#### Scenario: Clamped to the spread
- **WHEN** the user ⌥-drags a frame past the edge of the spread
- **THEN** the frame stops at the spread's edge

### Requirement: Snapping and alignment guides
While resizing or moving a frame, the app SHALL snap edges that come within 0.12 inch of a guide line to that line, and SHALL draw thin blue alignment lines wherever the frame's edges or center line up with another photo's edges or center, the safe zone, the fold or the spread's horizontal middle. Lines on the spread's own outer edges SHALL not be drawn.

#### Scenario: Snap to the fold
- **WHEN** the user drags a frame's edge to within 0.12 inch of the center fold
- **THEN** the edge lands exactly on the fold

#### Scenario: Snap targets
- **WHEN** a dragged edge comes near the spread edge, an outer or top/bottom safe-zone line, the inside margin beside the fold, the spread's horizontal middle, or another photo's edge
- **THEN** the edge snaps to that line
- **AND** when moving a frame, it also snaps to one gap away from another photo's edge

#### Scenario: Guides shown while dragging
- **WHEN** the user moves a frame so its top edge lines up with the top edge of another photo
- **THEN** a blue horizontal line is drawn across the spread at that edge
- **AND** the lines disappear when the drag ends

### Requirement: Hand-edited spreads
The app SHALL keep a spread's resized or moved frames as a custom arrangement, show "Custom (edited)" with a Reset button in the layout strip, and restore the automatic layout when Reset is clicked. Each resize or move drag SHALL be undone in one step.

#### Scenario: Reset a custom arrangement
- **WHEN** the user has resized a frame and then clicks Reset in the layout strip
- **THEN** the spread returns to its automatic layout

#### Scenario: Undo a resize
- **WHEN** the user resizes a frame and then chooses Undo (⌘Z)
- **THEN** all frames return to their positions before the drag

### Requirement: Exact position and size fields
The app SHALL show X, Y, W and H fields in the Photo panel for the selected framed photo, in the album's units (in, cm or px; up to 2 decimals, whole pixels for px). Entering a value SHALL set that frame exactly, without moving neighbouring frames. A value that would make the frame smaller than 0.5 inch or put any part of it outside the spread SHALL be refused with the status message "That position would put the photo outside the spread." The fields SHALL not be shown for the background photo.

#### Scenario: Set an exact width
- **WHEN** the album uses centimeters and the user types 10 in the W field for the selected photo
- **THEN** the frame becomes 10 cm wide, keeping its X and Y
- **AND** the spread is marked Custom (edited)

#### Scenario: Out of range value
- **WHEN** the user enters an X value that would push the frame past the right edge of the spread
- **THEN** the frame does not change and "That position would put the photo outside the spread." is shown

### Requirement: Drag a photo onto another frame to swap
The app SHALL let the user swap two photos on the same spread by dragging one out of its frame and releasing it over another frame. Each photo SHALL move to the other's frame keeping its own crop and design, the frames SHALL stay where they are, releasing anywhere else SHALL cancel, and one Undo SHALL reverse the whole swap.

#### Scenario: Switching from crop to swap
- **WHEN** the user drags inside a photo, changing its crop, and then moves the pointer outside that photo's frame
- **THEN** the drag switches from cropping to swapping and the photo's crop returns to what it was before the drag
- **AND** a floating preview of the photo, about 120 points on its longest side, follows the pointer
- **AND** the source frame fades to 40% opacity

#### Scenario: Target highlight
- **WHEN** the pointer is over another frame during a swap drag
- **THEN** that frame is highlighted with an accent fill and outline

#### Scenario: Successful swap
- **WHEN** the user releases the swap drag over another frame on the same spread
- **THEN** the two photos exchange frames, each keeping its own crop, scale, angle, opacity, border, corner radius and tone
- **AND** the frame positions and sizes are unchanged
- **AND** the dragged photo is selected in its new frame

#### Scenario: Swap under an automatic layout with different shapes
- **WHEN** the spread uses an automatic layout and swapping a horizontal and a vertical photo would make the layout pick different frames
- **THEN** the frames stay where they were and the spread is shown as Custom (edited)

#### Scenario: Swap that leaves the automatic layout unchanged
- **WHEN** the spread uses an automatic layout and the two swapped photos have the same shape, so the layout would not change
- **THEN** the spread keeps using its automatic layout and is not marked Custom (edited)

#### Scenario: Cancelled swap
- **WHEN** the user releases the swap drag over empty space, outside the spread, or over the photo's own frame
- **THEN** no photos move and the preview and highlight disappear

#### Scenario: Undo a swap
- **WHEN** the user swaps two photos by dragging and then chooses Undo (⌘Z)
- **THEN** both photos return to their original frames in one step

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
When several photos are selected, the box around them SHALL have eight handles. Dragging a handle SHALL resize the whole group: the gaps between photos SHALL keep their width, each row SHALL still run from edge to edge of the box, and the photos SHALL grow or shrink so the arrangement stays the same. Box edges SHALL snap to guides and other photos and stay on the spread; ⇧ on a corner SHALL keep the group's proportions. Each resize SHALL be one undo step.

#### Scenario: Stretch to fill the page
- **WHEN** two side-by-side photos with a 0.15 in gap are selected and the user drags the top handle up to the safe zone
- **THEN** both photos get taller by the same amount and the gap between them is still 0.15 in

#### Scenario: Rows with different numbers of photos
- **WHEN** the group has a row of 3 photos and rows of 4 photos and the user drags the right handle to the edge of the spread
- **THEN** every row ends exactly at the edge of the spread, with no white strip, and every gap keeps its width

#### Scenario: Too small
- **WHEN** the user drags a handle so far that a photo would be under 0.5 in
- **THEN** the group stops at its last valid size

### Requirement: Move a group with ⌥-drag
When several photos are selected, ⌥-dragging any of them SHALL move the whole group together, snapping the box around them and keeping it on the spread, as one undo step.

#### Scenario: Move the group
- **WHEN** three photos are selected and the user ⌥-drags one of them 2 in to the right
- **THEN** all three move 2 in to the right and keep their spacing

### Requirement: Photo context menu
The app SHALL offer, in a framed photo's context menu: Use as Spread Background, Swap with Previous, Swap with Next, Move to Previous Spread, Move to Next Spread, Reset Crop and Remove from Spread. The Photo panel SHALL offer the same swap, move, background and remove actions as buttons.

#### Scenario: Swap with Next
- **WHEN** the user chooses Swap with Next on the second photo of a spread
- **THEN** the second and third photos exchange places in the spread's photo order

#### Scenario: Swap at the end of the order
- **WHEN** the user chooses Swap with Previous on the first photo of a spread
- **THEN** nothing changes

#### Scenario: Remove from Spread
- **WHEN** the user chooses Remove from Spread
- **THEN** the photo is removed from the spread (it stays in the library) and the spread is laid out again with its first automatic layout

### Requirement: Move a photo to the previous or next spread
The app SHALL move a photo, with its crop and design, to the end of the previous or next spread when the user chooses Move to Previous Spread or Move to Next Spread, reset both spreads to their first automatic layout, and show the target spread with the photo selected. The app MUST NOT move a photo into a spread that already holds 14 photos.

#### Scenario: Move to Next Spread
- **WHEN** the user chooses Move to Next Spread on a photo of spread 2
- **THEN** the photo is added at the end of spread 3 and removed from spread 2
- **AND** spread 3 is shown with the photo selected

#### Scenario: Move to Previous Spread from the first spread
- **WHEN** the user chooses Move to Previous Spread on a photo of the first spread
- **THEN** nothing changes

#### Scenario: Move to Next Spread from the last spread
- **WHEN** the user chooses Move to Next Spread on a photo of the last spread
- **THEN** a new spread is created at the end holding that photo
- **AND** the new spread is shown with the photo selected

#### Scenario: Target spread is full
- **WHEN** the user chooses Move to Previous Spread and the previous spread already has 14 photos
- **THEN** the photo stays where it is and "That spread already has 14 photos." is shown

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

### Requirement: Edits are undoable
The app SHALL record every spread-editing action (adding, replacing, removing, swapping, moving between spreads, setting or removing a background, resizing, moving, exact field changes) so that Undo (⌘Z) reverts it and Redo (⇧⌘Z) reapplies it, keeping up to 100 undo steps.

#### Scenario: Undo a removal
- **WHEN** the user removes a photo from a spread and chooses Undo
- **THEN** the photo is back in its frame with its previous crop and design
