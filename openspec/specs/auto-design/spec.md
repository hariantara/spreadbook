# auto-design Specification

## Purpose
Auto Design turns the photos that are not yet on any spread into new, ready-laid-out spreads in one step, and generates the automatic layouts that every spread uses: photos inside the safe zone, off the center fold, and arranged to need as little cropping and empty space as possible.

## Requirements
### Requirement: Auto Design command
The app SHALL offer an "Auto Design Unused Photos" command in the Album menu with the shortcut ⇧⌘D, and an "Auto Design" button in the empty editor when the album has photos but no spreads.

#### Scenario: Run from the menu
- **WHEN** the user chooses Album → Auto Design Unused Photos or presses ⇧⌘D
- **THEN** the app lays out every unused photo into new spreads

#### Scenario: Button in the empty editor
- **WHEN** the album has imported photos but no spreads
- **THEN** the editor shows the message "Use Auto Design to lay out your photos, or add an empty spread." with an "Auto Design" button

### Requirement: Only unused photos are designed
The app SHALL include in Auto Design only photos that are not used on any spread, where a photo used as a spread background counts as used.

#### Scenario: Some photos already placed
- **WHEN** the user runs Auto Design and some photos are already in frames or used as a background
- **THEN** only the remaining photos are placed into new spreads
- **AND** existing spreads are left unchanged

#### Scenario: No photos imported
- **WHEN** the user runs Auto Design and the album has no photos
- **THEN** no spreads are created and the status message "Import some photos first." is shown

#### Scenario: Everything already placed
- **WHEN** the user runs Auto Design and every photo is already used
- **THEN** no spreads are created and the status message "All photos are already placed." is shown

### Requirement: Chronological order
The app SHALL fill new spreads with the unused photos in library order, which is chronological by capture time; photos with a capture time come before photos without one, and photos with equal or no capture time are ordered by file name using natural (number-aware) sorting.

#### Scenario: Photos from a shoot
- **WHEN** Auto Design runs on photos taken at different times
- **THEN** the earliest photos go on the first new spread and later photos on later spreads
- **AND** within a spread the photos keep that order in the default layout

#### Scenario: Photos without capture time
- **WHEN** some unused photos have no capture time
- **THEN** they are placed after all photos that have one, ordered by file name (for example "IMG_2" before "IMG_10")

### Requirement: Photos per spread
The app SHALL size new spreads from the album's "Photos per spread (Auto Design)" setting (1 to 14, default 3), repeating the pattern target, target − 1, target + 1 (never more than 14), target, so the album has some variety.

#### Scenario: Default setting of 3
- **WHEN** Auto Design runs with photos per spread set to 3 on 20 unused photos
- **THEN** seven spreads are created holding 3, 2, 4, 3, 3, 2 and 3 photos

#### Scenario: One photo per spread
- **WHEN** photos per spread is set to 1
- **THEN** each new spread holds exactly one photo

#### Scenario: Last spread takes what is left
- **WHEN** fewer photos remain than the next spread size
- **THEN** the last spread holds the remaining photos

### Requirement: No lone photo at the end
The app SHALL avoid leaving a single photo alone on the final spread when photos per spread is more than 2, by adding it to the spread before it. When that spread already holds 14 photos the app SHALL instead put one photo fewer on it, so the last spread holds two. No spread made by Auto Design SHALL hold more than 14 photos.

#### Scenario: One photo would be left over
- **WHEN** photos per spread is 3 and placing the next spread would leave exactly one photo
- **THEN** that photo is added to the current spread instead of starting a spread of its own

#### Scenario: Full spread with one photo left over
- **WHEN** photos per spread is 13, the next spread would hold 14 photos and exactly one photo would be left over
- **THEN** that spread holds 13 photos and the last spread holds 2

### Requirement: Result of Auto Design
The app SHALL append the new spreads after the existing spreads, select the first new spread, clear any photo selection, report "Created N spread(s)." and allow the whole action to be undone in one step.

#### Scenario: Spreads added to an existing album
- **WHEN** the album has 5 spreads and Auto Design creates 4 more
- **THEN** the new spreads become spreads 6 to 9, spread 6 is selected and the status reads "Created 4 spreads."

#### Scenario: Undo
- **WHEN** the user presses ⌘Z right after Auto Design
- **THEN** all spreads created by that Auto Design are removed

### Requirement: Best layout applied by default
The app SHALL give each new or changed spread the highest-ranked automatic layout for its photos, and SHALL rank layouts so that photos need less cropping, have more even sizes, leave less empty space and are not made very small.

#### Scenario: New spread from Auto Design
- **WHEN** Auto Design creates a spread
- **THEN** the spread shows the first (best-ranked) layout of its layout list

#### Scenario: Layout that fits the photos' shapes
- **WHEN** two layouts are possible and one keeps each frame close to its photo's own shape
- **THEN** that layout ranks ahead of one that would crop the photos more

#### Scenario: Tiny frames avoided
- **WHEN** a layout would make a photo's shorter side less than about 14% of the shorter side of its page area
- **THEN** that layout ranks lower

#### Scenario: Fill, fit and in-between variants
- **WHEN** layouts are generated for a group of photos
- **THEN** each arrangement is offered filling the whole area (cropping photos), fitted inside it with white space around (no cropping), and halfway between the two

### Requirement: Layouts keep photo order
The app SHALL lay photos out by splitting the area into side-by-side or stacked blocks while keeping the spread's photo order, so the first photo is in the first frame of every automatic layout.

#### Scenario: Up to 6 photos on a page
- **WHEN** a page or area holds 6 photos or fewer
- **THEN** every possible side-by-side/stacked arrangement in photo order is considered

#### Scenario: More than 6 photos on a page
- **WHEN** a page or area holds more than 6 photos
- **THEN** the app considers rows or columns of up to 5 photos each, and "hero" arrangements with the first or last photo large next to, above or below a grid of the others

### Requirement: Safe zone and spacing
The app SHALL keep automatically placed frames inside the safe zone (left/right, top/bottom and inside margins, where the inside margin is the safe zone inside plus the inside trim), with the album's "space between photos" between neighbouring frames, and SHALL limit each margin to one third of the smaller of the page width and page height.

#### Scenario: Default 12 × 12 in album
- **WHEN** the album uses the default 0.5 in safe zone and 0.15 in spacing
- **THEN** generated frames start at least 0.5 in from the outer, top and bottom edges and from the fold, with 0.15 in between photos

#### Scenario: Very large margin
- **WHEN** a margin is larger than one third of the page's shorter side
- **THEN** layouts use one third of the page's shorter side for that margin instead

### Requirement: Photos stay off the center fold
The app SHALL, by default, split a spread's photos between the left and right pages so that no frame crosses the center fold, keeping the number of photos on each side roughly balanced.

#### Scenario: Several photos on a spread
- **WHEN** a spread with 4 photos uses the Auto pages setting and "Full spread layouts" is off
- **THEN** the photos are divided between the left and right page in photo order, with balanced splits (such as 2 + 2) ranked ahead of uneven ones (such as 1 + 3)

#### Scenario: Many photos
- **WHEN** a spread has 6 or more photos
- **THEN** only page splits within about two photos of an even split are considered

#### Scenario: Single photo
- **WHEN** a spread holds one photo
- **THEN** layouts on the right page rank first, then the left page
- **AND** a layout across the whole spread is still offered, ranked lower, even when full spread layouts are off

#### Scenario: Full spread layouts allowed
- **WHEN** "Full spread layouts" is turned on in the album settings and the spread uses the Auto pages setting
- **THEN** layouts running across the fold are offered alongside the page-split ones, with no extra ranking penalty

### Requirement: Background-photo spreads
The app SHALL, for a spread that has a background photo, generate layouts that keep the other photos in a strip or band so most of the background stays visible, and offer up to 40 such layouts.

#### Scenario: Strip positions
- **WHEN** a spread has a background photo and some framed photos
- **THEN** layouts place the photos in a vertical strip along the left or right outer edge, a strip on the left page by the fold, a band along the bottom or top of the spread, a band at the bottom of the right page, or split between strips on both outer edges
- **AND** outer-edge strips rank first, then the bottom band

#### Scenario: Strip size depends on photo count
- **WHEN** the spread has up to 6 framed photos
- **THEN** strips are offered at 30%, 45% and 60% of the page's usable width (bands at 80% of that share of the usable height)
- **AND** with 7 to 9 photos only 45% and 60% are offered, and with 10 or more only 60%, using fewer strip positions

#### Scenario: Layout strip label
- **WHEN** a spread has a background photo
- **THEN** the layout strip reads "Spread N: X matching layouts with background"
