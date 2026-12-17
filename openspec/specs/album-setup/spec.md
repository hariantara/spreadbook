# album-setup Specification

## Purpose
Define an album's physical and print specifications (page size, resolution, units, safe zone, trim, first/last page, design defaults and color profile), when starting a new album and while working on it, and let users save and share these specifications as presets.

## Requirements
### Requirement: Default album specifications
A brand-new album with no saved or restored state SHALL use a 12 × 12 in finished page, 300 DPI, inches as units, sRGB color profile, a 0.5 in safe zone on every side, 0.125 in trim left/right and top/bottom, no inside trim, full spreads at the start and end, full spread layouts turned off, 0.15 in space between photos, 3 photos per spread for Auto Design, and a white background.

#### Scenario: First launch
- **WHEN** the app is started for the first time
- **THEN** the album is 12 × 12 in per page with a 24.25 × 12.25 in exported spread at 300 DPI

### Requirement: New Album window
The app SHALL open a New Album window from File → New Album… (⌘N) with two tabs, "Standard Size" and "Custom". It SHALL start from the current album's specifications with units switched to centimeters and the page size set to the selected standard size (Square, 30 × 30 cm by default). "Create Album" (Return) SHALL replace the current album with a new, empty, untitled album using the chosen specifications; "Cancel" (Esc) SHALL change nothing.

#### Scenario: Create a standard album
- **WHEN** the user opens New Album, keeps Square 30 × 30 cm and clicks Create Album
- **THEN** a new empty album titled "Untitled Album" with 30 × 30 cm pages and no photos, bins or spreads is shown
- **AND** it is not marked as edited

### Requirement: Creating a new album can be undone
Creating a new album SHALL be undoable, and when the current album has photos the New Album window SHALL note "Your current album stays available with Undo (⌘Z).".

#### Scenario: Undo a new album
- **WHEN** the user creates a new album while an album with photos is open and then presses ⌘Z
- **THEN** the previous album's photos, spreads and settings come back

### Requirement: Standard album sizes
The Standard Size tab SHALL offer three formats, Square, Landscape and Portrait, each with five page sizes in centimeters (width × height): Square 20×20, 25×25, 30×30, 35×35, 40×40; Landscape 25×20, 30×20, 30×25, 35×25, 40×30; Portrait 20×25, 20×30, 25×30, 25×35, 30×40. Switching format SHALL keep the same position in the size list. The tab SHALL show the open spread size in cm and the exported spread size in pixels at the current DPI, trim included.

#### Scenario: Switching format keeps the size position
- **WHEN** Square 30 × 30 cm (third size) is selected and the user clicks Landscape
- **THEN** Landscape 30 × 25 cm is selected

#### Scenario: Size summary
- **WHEN** Square 30 × 30 cm is selected at 300 DPI with 0.125 in trim
- **THEN** the tab shows "Open spread: 60 cm × 30 cm" and the exported spread pixel size with "trim included"

### Requirement: Album Settings window
The app SHALL open Album Settings from the toolbar, Album → Album Settings… (⇧⌘,) or "Edit Album Settings…" in the Album Info panel, showing the same specifications form as the New Album Custom tab filled with the current album's values. "Apply" (Return) SHALL apply the edits to the current album as one undoable step; "Cancel" (Esc) SHALL discard them. Applying unchanged settings SHALL do nothing.

#### Scenario: Cancel discards edits
- **WHEN** the user changes the DPI to 600 in Album Settings and clicks Cancel
- **THEN** the album keeps its previous DPI

#### Scenario: Undo settings change
- **WHEN** the user applies a new page size and then presses ⌘Z
- **THEN** the previous page size is restored

### Requirement: Units and DPI
The specifications form SHALL let the user enter the print resolution in DPI and choose units of in, cm or px. All lengths SHALL be shown and entered in the chosen unit (px converted with the album's DPI), shown with up to 2 decimals (whole numbers for px), and negative entries SHALL be treated as 0. Changing the unit SHALL not change any actual size.

#### Scenario: Switch to centimeters
- **WHEN** the page is 12 in wide and the user switches units to cm
- **THEN** the page width is shown as 30.48 cm and the album size is unchanged

#### Scenario: Pixels follow the DPI
- **WHEN** units are px and the DPI is 300
- **THEN** a 0.5 in safe zone is shown as 150 px

### Requirement: Output dimensions
The form SHALL take the spread width and height as the size of the exported spread file including trim, and SHALL show the resulting finished page size after trim. The finished page width SHALL be (spread width − 2 × left/right trim) ÷ 2 and the page height SHALL be spread height − 2 × top/bottom trim, never less than 0.1 in. The exported spread SHALL be (2 × page width + 2 × left/right trim) × (page height + 2 × top/bottom trim) at the album DPI, rounded to whole pixels.

#### Scenario: Exported pixel size
- **WHEN** the page is 12 × 12 in with 0.125 in trim at 300 DPI
- **THEN** the exported spread is 7275 × 3675 px

#### Scenario: Entering the spread width
- **WHEN** the left/right trim is 0.125 in and the user enters a spread width of 24.25 in
- **THEN** the finished page is 12 in wide

### Requirement: Allowed ranges
When settings are applied or a new album is created, the app SHALL limit values to: page width and height 2–40 in, DPI 72–1200, each safe zone value 0 to a quarter of the smaller page side, left/right and top/bottom trim 0–2 in, inside trim 0 to a quarter of the smaller page side, space between photos 0–2 in, and photos per spread 1–14. Invalid (non-numeric or infinite) values SHALL become the lower limit.

#### Scenario: DPI too high
- **WHEN** the user enters 5000 DPI and applies
- **THEN** the album uses 1200 DPI

#### Scenario: Oversized safe zone
- **WHEN** the page is 12 × 12 in and the user enters a 5 in safe zone
- **THEN** the album uses a 3 in safe zone

### Requirement: Layout type (first/last spread and full spread layouts)
The form SHALL let the user choose whether the album starts and ends with a full spread or a single page, and whether to "Include full spread layouts (photos across the fold)". A single-page start SHALL limit the first spread to the right page; a single-page end SHALL limit the last spread (when there are several) to the left page, and those spreads SHALL show a note instead of a page choice. With full spread layouts off, layouts SHALL keep photos off the fold.

#### Scenario: Album starts with a single page
- **WHEN** "Starts with" is set to Single page
- **THEN** the first spread places photos on the right page only
- **AND** its Spread panel says "First page of the album (right page only)"

#### Scenario: Only one spread
- **WHEN** the album ends with a single page but has only one spread and starts with a full spread
- **THEN** that spread uses both pages

### Requirement: Safe zone and trim
The form SHALL let the user set the safe zone (left/right, top/bottom, inside next to the fold) and the trim (left/right, top/bottom, inside). Photos SHALL be laid out at least the safe-zone distance inside the trim line; the inside trim SHALL add to the inside safe zone as space kept free on each side of the fold. Left/right and top/bottom trim SHALL be added around the spread in exported files.

#### Scenario: Inside trim widens the gutter
- **WHEN** the inside safe zone is 0.5 in and the inside trim is 0.25 in
- **THEN** generated layouts keep 0.75 in free on each side of the fold

### Requirement: Design defaults and color profile
The form SHALL let the user set the space between photos, the number of photos per spread used by Auto Design (1–14, with a stepper), the spread background color, and the color profile (sRGB, Adobe RGB (1998) or Display P3). It SHALL show the resulting exported spread size in pixels with the chosen color profile.

#### Scenario: Photos per spread limits
- **WHEN** the user steps photos per spread up from 14
- **THEN** the value stays at 14

### Requirement: Saved presets
The form SHALL let the user save the current specifications as a named preset, pick a saved preset to load all its specifications into the form, and delete the selected preset without confirmation. Presets SHALL be shared by all albums and listed in natural name order after "[New Preset]". Saving SHALL trim the name, ignore an empty name, prefill the selected preset's name, replace a preset with the same name (ignoring letter case), and limit values to the allowed ranges.

#### Scenario: Save a lab preset
- **WHEN** the user clicks Save Preset…, enters "My Lab 30×30 cm" and saves
- **THEN** "My Lab 30×30 cm" appears in the Preset list and is selected
- **AND** it is available in every album, in both New Album and Album Settings

#### Scenario: Overwrite by name
- **WHEN** a preset "my lab" exists and the user saves a preset named "My Lab"
- **THEN** the existing preset's specifications are replaced instead of a second preset being added

#### Scenario: Load a preset
- **WHEN** the user picks a saved preset
- **THEN** every field of the form takes the preset's values

### Requirement: Import and export presets
The form's Share menu SHALL offer "Export Presets…" (disabled when there are no presets), which writes all presets to a JSON file named "Spreadbook Presets.json" by default, and "Import Presets…", which adds the presets from such a file, replaces presets with exactly the same name, limits values to the allowed ranges, and reports "Imported N preset(s).". Errors SHALL be reported as "That file doesn't contain Spreadbook presets." or "Couldn't export presets: <reason>".

#### Scenario: Share presets with a colleague
- **WHEN** the user exports presets and a colleague imports that file
- **THEN** the colleague's preset list contains those presets and shows "Imported 3 presets." for three presets

#### Scenario: Wrong file
- **WHEN** the user imports a JSON file that is not a presets file
- **THEN** "That file doesn't contain Spreadbook presets." is shown and the preset list is unchanged

### Requirement: Album Info panel
The side panel SHALL show a collapsible "Album Info" section titled with the finished page size, listing full spread layouts (Yes/No), spread width and height with trim, the trim and safe-zone values, first and last spread (Double page or Single page), spread and placed-photo counts, and horizontal/vertical/square counts, plus an "Edit Album Settings…" button. A photo SHALL count as horizontal above a 1.05 width/height ratio, vertical below 0.95, else square.

#### Scenario: Album statistics
- **WHEN** the album has 5 spreads and 40 photos of which 30 are placed, 25 horizontal and 15 vertical
- **THEN** the panel shows "5 spreads · 30 of 40 photos placed" and "40 photos: 25 horizontal, 15 vertical, 0 square"

### Requirement: Album Preferences panel
The side panel SHALL show a collapsible "Album Preferences" section with the color profile, a "Fill the whole spread" switch and the units, and changing any of them SHALL apply to the album immediately as an undoable change.

#### Scenario: Change units from the side panel
- **WHEN** the user picks cm in Album Preferences
- **THEN** Album Info, rulers and length fields show centimeters right away
- **AND** ⌘Z switches back to the previous unit


### Requirement: Fill the whole spread (edge to edge)
The album SHALL have a "Fill the whole spread" setting, off by default, in Album Preferences and Album Settings → Design. When it is on, generated layouts SHALL ignore the safe zone and the space between photos and SHALL only offer layouts that fill their area by cropping, so photos cover the spread with no white space. Whether photos cross the fold SHALL still follow the full spread layouts setting.

#### Scenario: Two photos edge to edge
- **WHEN** the setting is on and a spread holds 2 photos with full spread layouts off
- **THEN** each photo fills one page completely, meeting at the fold

#### Scenario: One photo on an Auto spread
- **WHEN** the setting is on and an Auto spread holds 1 photo
- **THEN** the photo fills both pages

#### Scenario: Export runs over the trim
- **WHEN** the setting is on and the album is exported
- **THEN** photos at the outer edges extend over the trim so no white shows after cutting

#### Scenario: Turning it on resets hand-edited frames
- **WHEN** a spread has hand-edited frames and the user turns the setting on
- **THEN** that spread goes back to a generated layout, as with other layout settings

#### Scenario: Older albums
- **WHEN** an album saved before this setting existed is opened
- **THEN** the setting is off and its layouts are unchanged

### Requirement: Existing spreads when settings change
Applying new settings SHALL keep all photos and spreads. When the change affects layout geometry (page size, safe zone, inside trim, space between photos, full spread layouts, or the first/last single page), the app SHALL discard hand-resized or moved frames on every spread, returning them to generated layouts. Other changes (such as DPI, units, color profile, background color, outer trim or photos per spread) SHALL keep hand-edited frames.

#### Scenario: Page size change resets hand-edited frames
- **WHEN** a spread has hand-resized frames and the user changes the page size
- **THEN** that spread shows a generated layout for the new page size with the same photos

#### Scenario: DPI change keeps hand-edited frames
- **WHEN** a spread has hand-resized frames and the user changes only the DPI
- **THEN** the hand-resized frames stay as they were
