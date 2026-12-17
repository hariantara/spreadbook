# spread-layouts Specification

## Purpose
Lets the user pick, cycle, save and reset the layout of each spread from the layout strip above the editor, choose which pages a spread's photos use, and add, delete, reorder and overview the spreads of the album.

## Requirements
### Requirement: Layout strip header
The app SHALL show, above the selected spread, a layout strip whose header reads "Spread N: X matching layouts" (with " with background" appended when the spread has a background photo), or "Spread N: add photos to see layouts" when there are no layouts.

#### Scenario: Spread with photos
- **WHEN** spread 3 with four photos is selected
- **THEN** the header reads "Spread 3: X matching layouts", where X is the number of generated layouts

#### Scenario: Empty spread
- **WHEN** the selected spread has no photos
- **THEN** the header reads "Spread N: add photos to see layouts" and no layout rows are shown

### Requirement: Match photo order row
The app SHALL show a "Match photo order" row of up to 60 layout thumbnails that keep the spread's photo order, best first, highlight the layout in use, and apply a layout when its thumbnail is clicked.

#### Scenario: Choose a layout
- **WHEN** the user clicks a thumbnail in the Match photo order row
- **THEN** the spread uses that layout, any hand-edited frames are discarded, and the thumbnail is highlighted

#### Scenario: Arrows step through layouts
- **WHEN** the user clicks the left or right arrow of the Match photo order row
- **THEN** the previous or next layout is applied and the row scrolls to keep it in view

#### Scenario: Layout limit
- **WHEN** a spread's photos allow more than 60 distinct arrangements
- **THEN** only the 60 best-ranked distinct layouts are offered (40 for a spread with a background photo)

### Requirement: Cycling layouts with the keyboard
The app SHALL apply the next layout of the selected spread with ⌘L (Album → Next Layout) and the previous one with ⇧⌘L (Album → Previous Layout), wrapping around at the ends.

#### Scenario: Next layout
- **WHEN** the selected spread uses layout 1 of 12 and the user presses ⌘L
- **THEN** layout 2 is applied

#### Scenario: Wrap around
- **WHEN** the selected spread uses the last layout and the user presses ⌘L
- **THEN** the first layout is applied

#### Scenario: Hand-edited spread
- **WHEN** the spread has hand-edited frames and the user presses ⌘L or ⇧⌘L
- **THEN** the hand edits are discarded and a generated layout is applied

#### Scenario: Only one layout
- **WHEN** the spread has one layout or none
- **THEN** ⌘L and ⇧⌘L do nothing

### Requirement: Rearrange photos row
The app SHALL show a "Rearrange photos" row of up to 40 layouts that change the photo order (for example grouping horizontal and vertical photos) to find better fits, but only for spreads with 3 or more photos, no background photo, and at least one horizontal (or square) and one vertical photo.

#### Scenario: Apply a rearranged layout
- **WHEN** the user clicks a thumbnail in the Rearrange photos row
- **THEN** the spread's photos are reordered to match it and the layout is applied
- **AND** if the result is one of the Match photo order layouts, that layout is highlighted there; otherwise the spread shows as "Custom (edited)"

#### Scenario: All photos the same orientation
- **WHEN** a spread with 3 or more photos and no background has only horizontal or only vertical photos
- **THEN** the row shows the note "Photos can be rearranged only when the spread has both horizontal and vertical photos."

#### Scenario: Fewer than 3 photos or a background
- **WHEN** a spread has fewer than 3 photos or has a background photo
- **THEN** the Rearrange photos row is not shown

### Requirement: Saving layouts as templates
The app SHALL offer a "Save as Template" button for any spread with photos that saves the current arrangement, relative to the spread size, so it can be reused on spreads with the same number of photos in any album and any album size.

#### Scenario: Save a new template
- **WHEN** the user clicks Save as Template on a spread with 5 photos
- **THEN** the arrangement is saved and the status reads "Saved as a template for 5 photos."
- **AND** the template is kept after the app is restarted

#### Scenario: Duplicate template
- **WHEN** the user saves an arrangement that is already saved
- **THEN** no new template is added and the status reads "This layout is already saved as a template."

### Requirement: My templates row
The app SHALL show a "My templates" row containing the saved templates whose photo count equals the spread's photo count, apply a template when clicked, highlight a template that matches the spread's current frames, and delete a template through its "Delete Template" context-menu item.

#### Scenario: Apply a template
- **WHEN** the user clicks a template in the My templates row
- **THEN** the spread's frames are set to the template scaled to the album's spread size and the template is highlighted

#### Scenario: No matching templates
- **WHEN** no saved template has the same number of photos as the spread
- **THEN** the My templates row is not shown

#### Scenario: Delete a template
- **WHEN** the user right-clicks a template thumbnail and chooses Delete Template
- **THEN** the template is removed from every album's My templates row
- **AND** spreads already using that arrangement keep their frames

### Requirement: Custom (edited) state and Reset
The app SHALL mark a spread whose frames differ from the generated layouts (after resizing or moving frames, applying a template, or a rearranged layout that is not in the list) with a "Custom (edited)" label and a "Reset" button that returns it to the generated layout it was based on.

#### Scenario: Frames edited by hand
- **WHEN** the user resizes or moves a frame on a spread
- **THEN** the layout strip shows "Custom (edited)" with a Reset button and no Match photo order thumbnail is highlighted

#### Scenario: Reset
- **WHEN** the user clicks Reset
- **THEN** the hand-edited frames are discarded and the spread shows its selected generated layout again

#### Scenario: Album geometry changes
- **WHEN** the album settings change the page size, safe zone, inside trim, spacing, full spread layouts, or first/last single page
- **THEN** every spread's hand-edited frames are discarded and generated layouts are used

#### Scenario: Photos added or removed
- **WHEN** photos are dropped onto a spread or removed from it
- **THEN** its hand-edited frames are discarded and the first (best) layout is applied

### Requirement: Pages setting
The app SHALL offer a "Pages" picker in the Spread panel with the choices Auto, Both Pages, Left Page Only, Right Page Only and Across Spread, and SHALL regenerate the spread's layouts for the chosen pages, applying the first layout and discarding hand edits whenever the choice changes.

#### Scenario: Auto (default)
- **WHEN** a spread uses Auto
- **THEN** photos are split between both pages, and layouts across the fold are also offered when full spread layouts are enabled in the album settings (or always, ranked lower, for a single photo)

#### Scenario: Both Pages
- **WHEN** the user chooses Both Pages
- **THEN** only layouts that split the photos between the left and right page are offered, never across the fold

#### Scenario: Left or right page only
- **WHEN** the user chooses Left Page Only or Right Page Only
- **THEN** all of the spread's photos are laid out inside that page's safe zone and the other page stays empty

#### Scenario: Across Spread
- **WHEN** the user chooses Across Spread
- **THEN** the photos are laid out over the whole spread inside the outer safe zone, ignoring the fold

#### Scenario: Spread with a background photo
- **WHEN** a spread has a background photo
- **THEN** its layouts are the background strip layouts regardless of the Pages choice

### Requirement: Single first and last page
The app SHALL, when the album settings say the album starts with a single page, limit the first spread to the right page; and when it ends with a single page, limit the last spread (if the album has more than one spread) to the left page, showing the other half as a grey "Inside cover" area.

#### Scenario: Album starts with a single page
- **WHEN** the album starts with a single page and spread 1 is selected
- **THEN** its photos are laid out on the right page only, the left half shows "Inside cover"
- **AND** the Spread panel shows "First page of the album (right page only)" and "Change this in Album Settings → Layout type." instead of the Pages picker

#### Scenario: Album ends with a single page
- **WHEN** the album ends with a single page and the last spread (not also the first) is selected
- **THEN** its photos are laid out on the left page only, the right half shows "Inside cover", and the panel reads "Last page of the album (left page only)"

#### Scenario: Only one spread
- **WHEN** the album has a single spread, starts with full spread and ends with a single page
- **THEN** that spread is not limited to one page

### Requirement: Adding spreads
The app SHALL let the user add an empty spread after the selected spread (or at the end when none is selected) with Album → New Spread (⇧⌘N), the "+" button at the end of the spread strip, a click on the "Drop photos here for a new spread" area, or the "Add Empty Spread" button in the empty editor, and SHALL select it. Dropping photos on the "+" button or that area SHALL add a new spread holding them, at most 14.

#### Scenario: New empty spread
- **WHEN** spread 2 is selected and the user presses ⇧⌘N
- **THEN** an empty spread is inserted as spread 3 and selected, showing "Drag photos here"

#### Scenario: Drop photos after the last spread
- **WHEN** the user drops photos on the "Drop photos here for a new spread" area shown next to the last spread
- **THEN** a new spread holding those photos (at most the first 14) is added after it and selected

#### Scenario: More than 14 photos dropped
- **WHEN** the user drops 20 photos on the "+" button
- **THEN** a new spread holds the first 14 and "A spread can hold up to 14 photos. The first 14 were added." is shown

#### Scenario: Drop photos on the strip's + button
- **WHEN** the user drops 3 selected photos on the "+" at the end of the spread strip
- **THEN** a new spread holding the 3 photos is added at the end and selected

### Requirement: Photo limit per spread
The app SHALL allow at most 14 photos in frames on one spread, and the Spread panel SHALL show the count as "N of 14 photos".

#### Scenario: Too many photos dropped
- **WHEN** the user drops more photos onto a spread than it has room for
- **THEN** only as many as fit are added and the status reads "A spread can hold up to 14 photos."

### Requirement: Deleting spreads
The app SHALL delete a spread from the Spread panel's "Delete Spread" button or the spread strip's context menu, select the spread now at the same position (or the new last spread), return its photos to the unused pool, and allow undo.

#### Scenario: Delete a spread
- **WHEN** the user deletes spread 4 of 6
- **THEN** the album has 5 spreads, the former spread 5 (now 4) is selected, and the deleted spread's photos count as unused again

#### Scenario: Undo a delete
- **WHEN** the user presses ⌘Z after deleting a spread
- **THEN** the spread is restored in its place

### Requirement: Reordering spreads
The app SHALL move a spread one position left or right with the "Move Left" and "Move Right" buttons in the Spread panel or the same items in the spread strip's context menu.

#### Scenario: Move right
- **WHEN** the user chooses Move Right on spread 2 of 5
- **THEN** it becomes spread 3 and the former spread 3 becomes spread 2

#### Scenario: At the ends
- **WHEN** the selected spread is the first or last spread
- **THEN** Move Left or Move Right respectively is disabled in the Spread panel, and choosing it from the context menu does nothing

### Requirement: Navigating spreads
The app SHALL select the previous or next spread with ⌘← and ⌘→ (Album → Previous Spread / Next Spread), by clicking a thumbnail in the spread strip, or, when the editor is not zoomed in, by clicking a neighbouring spread shown at the side, and SHALL keep the selected spread scrolled into view in the spread strip.

#### Scenario: Keyboard navigation
- **WHEN** spread 3 is selected and the user presses ⌘→
- **THEN** spread 4 is selected and centred in the spread strip

#### Scenario: At the last spread
- **WHEN** the last spread is selected and the user presses ⌘→
- **THEN** the selection stays on the last spread

### Requirement: Spread Grid overview
The app SHALL show a "Spread Grid" section in the side panel with a two-column grid of numbered thumbnails of every spread, the total "N spreads (P pages)", the selected spread outlined, and selection of a spread when its thumbnail is clicked.

#### Scenario: Page count with single first page
- **WHEN** an album of 10 spreads starts with a single page and ends with a full spread
- **THEN** the Spread Grid reads "10 spreads (19 pages)"

#### Scenario: Jump to a spread
- **WHEN** the user clicks thumbnail 7 in the Spread Grid
- **THEN** spread 7 becomes the selected spread in the editor
