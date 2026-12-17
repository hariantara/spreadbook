# canvas-navigation Specification

## Purpose
Viewing the album and moving around it: the spread editor with its neighbours, rulers and guides, zooming and panning, the select and hand tools, switching spreads by strip, gesture, wheel or keyboard, and the collapsible side panel.

## Requirements
### Requirement: Spread editor display
The app SHALL show the current spread centred in the editor, fitted to the available space ("Fit"), with a drop shadow, a thin vertical center-fold line, and dashed outlines of the area inside the safe zone on each page. An empty spread SHALL show "Drag photos here", and when there are no spreads the editor SHALL show a short message with buttons to get started.

#### Scenario: Guides on the current spread
- **WHEN** a spread is shown in the editor
- **THEN** the center fold is drawn as a thin line and the safe zone of each page is outlined with a dashed line

#### Scenario: Single first or last page
- **WHEN** the album starts or ends with a single page and the first or last spread is shown
- **THEN** the unused half of that spread is greyed out and labelled "Inside cover"

#### Scenario: Empty album
- **WHEN** the album has no photos and no spreads
- **THEN** the editor shows "Import your photos to start an album." with New Album… and Import Photos… buttons

#### Scenario: No spreads yet
- **WHEN** the album has photos but no spreads
- **THEN** the editor shows "Use Auto Design to lay out your photos, or add an empty spread." with Auto Design, New Album… and Add Empty Spread buttons

### Requirement: Neighbouring spreads at the sides
At fit zoom, the app SHALL show the previous and next spreads faded at the left and right of the current spread, and clicking one SHALL make it the current spread. Neighbouring spreads SHALL be hidden while zoomed in.

#### Scenario: Click the next spread
- **WHEN** the user clicks the faded spread on the right
- **THEN** that spread becomes the current spread

### Requirement: Spread strip
The app SHALL show a strip of numbered spread thumbnails at the bottom of the window, with the current spread outlined in the accent color and a "+" button at the end that adds an empty spread after the current one. Clicking a thumbnail SHALL make it the current spread, and the strip SHALL scroll to centre the current spread whenever it changes. Each thumbnail's context menu SHALL offer Move Left, Move Right and Delete Spread.

#### Scenario: Select from the strip
- **WHEN** the user clicks the thumbnail numbered 7
- **THEN** spread 7 is shown in the editor and its thumbnail is outlined

#### Scenario: Current spread changes elsewhere
- **WHEN** the user presses ⌘→ to go to a spread whose thumbnail is off screen
- **THEN** the strip scrolls so that thumbnail is centred

### Requirement: Scrolling the strips with wheel or trackpad
The app SHALL scroll the spread strip, and the layout rows above the spread, sideways with a sideways swipe and also with an up/down mouse wheel or an up/down swipe on a trackpad or Magic Mouse while the pointer is over them.

#### Scenario: Mouse wheel scrolls the strip
- **WHEN** the pointer is over the spread strip and the user rolls a mouse wheel down
- **THEN** the strip scrolls sideways instead of switching spreads

### Requirement: Spread Grid
The app SHALL show, in the side panel's Spread Grid section, all spreads as numbered thumbnails in two columns with the total "N spreads (P pages)", where single first/last pages count as one page. The current spread SHALL be outlined, and clicking a thumbnail SHALL make it the current spread.

#### Scenario: Jump using the grid
- **WHEN** the user clicks spread 12 in the Spread Grid
- **THEN** spread 12 becomes the current spread

### Requirement: Canvas zoom
The app SHALL let the user zoom the editor between fit (100%) and 600%: Zoom In (⌘=) multiplies the zoom by 1.5, Zoom Out (⌘−) divides it by 1.5, Zoom to Fit (⌘0) returns to fit and recentres, and a trackpad pinch zooms around the point where the pinch started. A zoom control at the bottom-right SHALL show "Fit" or the current percentage with zoom-out, fit and zoom-in buttons. The zoom level SHALL stay the same when switching spreads.

#### Scenario: Zoom control buttons
- **WHEN** the editor is at fit
- **THEN** the zoom control shows "Fit" and its zoom-out button is disabled
- **AND** at 600% its zoom-in button is disabled

#### Scenario: Pinch
- **WHEN** the user pinches outwards on the trackpad over a photo
- **THEN** the editor zooms in around the point where the pinch started

### Requirement: Double-click to zoom
The app SHALL zoom the editor to 250% when the user double-clicks it at fit, keeping the clicked point under the pointer, and SHALL return to fit when the user double-clicks while zoomed in. Double-clicks on the ruler strips along the top and left and on the bottom 40 points of the editor (where the controls are) SHALL not zoom.

#### Scenario: Double-click to zoom on a spot
- **WHEN** the spread is at fit and the user double-clicks on a face in a photo
- **THEN** the editor zooms to 250% with that face staying under the pointer
- **AND** the photo under the pointer is also selected

#### Scenario: Double-click again to fit
- **WHEN** the editor is zoomed in and the user double-clicks
- **THEN** the spread returns to fit and is centred

#### Scenario: Keyboard zoom limits
- **WHEN** the user presses ⌘= repeatedly
- **THEN** the zoom grows by 1.5× each time and stops at 600%

### Requirement: Panning a zoomed spread
While zoomed in, the app SHALL pan the spread when the user scrolls (two-finger trackpad scroll or mouse wheel) over the editor, or drags with the hand tool. Panning SHALL be limited so that part of the spread always stays on screen: each edge of the spread can be brought at most 60 points inside the matching edge of the editor. Switching to another spread SHALL reset the pan to centred.

#### Scenario: Scroll to pan
- **WHEN** the editor is at 300% and the user scrolls up on the trackpad
- **THEN** the spread moves within the editor and no spread switch happens

#### Scenario: Pan limit
- **WHEN** the user keeps scrolling in one direction while zoomed in
- **THEN** the spread stops moving once its edge is 60 points inside the editor's edge

### Requirement: Select tool and hand tool
The app SHALL provide a select tool and a hand tool, chosen from the toolbar or the View menu (Select Tool / Hand Tool), or by pressing V (select) and H (hand) without ⌘, ⌃ or ⌥ while not typing in a text field and with no sheet open. The select tool SHALL be the default and SHALL allow clicking and editing photos. With the hand tool, the editor SHALL show an open-hand cursor (closed while dragging), and drags on the spread SHALL navigate instead of editing photos.

#### Scenario: Switch with the keyboard
- **WHEN** the user presses H
- **THEN** the hand tool is selected and dragging on the spread no longer moves or crops photos

#### Scenario: Typing is not a shortcut
- **WHEN** the user is typing in a text field and types the letter h
- **THEN** the letter is typed and the tool does not change

### Requirement: Dragging with the hand tool to switch spreads
At fit zoom, dragging sideways with the hand tool SHALL slide the pages with the pointer and, on release, SHALL go to the next spread for a drag (including its predicted flick) of more than 120 points to the left, or to the previous spread for more than 120 points to the right; otherwise the pages slide back. Past the first or last spread the pages SHALL resist, moving only a quarter of the drag distance. While zoomed in, dragging with the hand tool SHALL pan instead.

#### Scenario: Swipe to the next spread
- **WHEN** at fit the user drags the page 200 points to the left with the hand tool and releases
- **THEN** the next spread becomes the current spread

#### Scenario: Resistance at the last spread
- **WHEN** the last spread is shown and the user drags left with the hand tool
- **THEN** the pages move only a quarter as far as the pointer and spring back on release

### Requirement: Trackpad swipes switch spreads
At fit zoom with the pointer over the editor, the app SHALL go to the next spread on a sideways two-finger trackpad swipe to the left of more than 90 points and to the previous spread on a swipe to the right, at most once per swipe, and SHALL also respond to three-finger swipes between pages. Other trackpad scrolling over the editor at fit SHALL do nothing.

#### Scenario: Two-finger swipe
- **WHEN** at fit the user swipes two fingers to the left on the trackpad over the editor
- **THEN** the next spread is shown, and continuing the same swipe does not skip further

#### Scenario: Three-finger swipe
- **WHEN** macOS is set to swipe between pages with three fingers and the user swipes right with three fingers
- **THEN** the previous spread is shown

### Requirement: Mouse wheel switches spreads
At fit zoom with the pointer over the editor, the app SHALL go to the next spread when a mouse scroll wheel is rolled down or right and to the previous spread when it is rolled up or left, by the physical direction regardless of the natural-scrolling setting, at most once every 0.3 seconds. Switching SHALL stop at the first and last spreads.

#### Scenario: Mouse wheel
- **WHEN** at fit the user rolls a mouse wheel down one notch over the editor
- **THEN** the next spread is shown

#### Scenario: Last spread
- **WHEN** the last spread is shown and the user rolls the wheel down
- **THEN** the last spread stays shown

### Requirement: Keyboard spread navigation
The app SHALL go to the previous spread with ⌘← and the next spread with ⌘→ (Album menu: Previous Spread / Next Spread), stopping at the first and last spreads, and SHALL deselect the photo when the spread changes.

#### Scenario: Next spread by keyboard
- **WHEN** spread 3 is shown and the user presses ⌘→
- **THEN** spread 4 is shown with no photo selected

### Requirement: Rulers
The app SHALL show a ruler along the top and the left of the editor in the album's units (in, cm or px), with 0 at the spread's top-left corner, labelled major ticks at the smallest of 0.1, 0.2, 0.5, 1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000 or 5000 units that is at least 50 points apart on screen, and four minor ticks between them. The rulers SHALL follow zooming, panning and hand-tool dragging.

#### Scenario: Ruler follows zoom
- **WHEN** the user zooms in
- **THEN** the ruler ticks spread apart and switch to smaller labelled steps, staying aligned with the spread

### Requirement: Collapsible side-panel sections
The app SHALL let the user minimize or expand each side-panel section (Album Info, Album Preferences, Spread, Photo, Spread Grid, Tips) by clicking its title, showing a chevron that points right when minimized and down when expanded. Sections SHALL start expanded and each section's state SHALL be remembered between launches.

#### Scenario: Minimize a section
- **WHEN** the user clicks the Tips title
- **THEN** the Tips content is hidden and only its title remains

#### Scenario: Remembered after relaunch
- **WHEN** the user minimizes Spread Grid, quits and reopens the app
- **THEN** Spread Grid is still minimized
