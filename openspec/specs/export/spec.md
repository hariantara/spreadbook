# export Specification

## Purpose
Produces print-ready files from the album: every spread, or a chosen range, rendered at the album's DPI and color profile with trim included, as JPG, TIFF, PNG or a single PDF, optionally split into single pages named like the printed book.

## Requirements
### Requirement: Opening the Export window
The app SHALL open the Export window from File → Export Album… (⇧⌘E) when the album has at least one spread, and SHALL otherwise show the alert "There are no spreads to export yet. Import photos and use Auto Design first."

#### Scenario: Album with spreads
- **WHEN** the user presses ⇧⌘E and the album has spreads
- **THEN** the Export window opens

#### Scenario: Album without spreads
- **WHEN** the user presses ⇧⌘E and the album has no spreads
- **THEN** the alert "There are no spreads to export yet. Import photos and use Auto Design first." is shown and no window opens

### Requirement: Export summary
The app SHALL show at the top of the Export window "Exporting N spread(s)" for the current selection and a line with the output size: for spreads "W × H px at D DPI, trim included, <color profile>", and for single pages "P page file(s), about W × H px at D DPI".

#### Scenario: Default 12 × 12 in album
- **WHEN** the album is 12 × 12 in pages with 0.125 in trim on the outer and top/bottom edges, 300 DPI and sRGB
- **THEN** the summary reads "7275 × 3675 px at 300 DPI, trim included, sRGB"

#### Scenario: Single pages selected
- **WHEN** the same album has 10 full spreads and "Export as single pages" is on
- **THEN** the summary reads "20 page files, about 3638 × 3675 px at 300 DPI"

### Requirement: Output folder
The app SHALL require an output folder, chosen with a "Choose…" button that opens a folder picker able to create new folders, show the chosen path (or "No folder chosen"), and keep "Export for Print" disabled until a folder is chosen.

#### Scenario: No folder yet
- **WHEN** the Export window opens for the first time
- **THEN** it shows "No folder chosen" and the Export for Print button is disabled

#### Scenario: Folder chosen
- **WHEN** the user chooses a folder
- **THEN** its path is shown and Export for Print becomes available (if at least one spread is selected)

### Requirement: Output formats
The app SHALL offer the formats JPG, TIFF, PNG and "PDF (one file)", with a JPG quality slider from 60% to 100% in 1% steps (default 95%) shown for JPG and PDF, and a note describing the chosen format.

#### Scenario: JPG
- **WHEN** the user exports as JPG at 90%
- **THEN** one .jpg file is written per spread (or page) at 90% quality
- **AND** the note reads "One JPG file per spread. Accepted by most album labs."

#### Scenario: TIFF
- **WHEN** the user exports as TIFF
- **THEN** one lossless LZW-compressed .tif file is written per spread (or page) and no quality slider is shown

#### Scenario: PNG
- **WHEN** the user exports as PNG
- **THEN** one lossless .png file is written per spread (or page) and no quality slider is shown

#### Scenario: PDF
- **WHEN** the user exports as PDF (one file)
- **THEN** a single PDF named after the album file (or "Album.pdf" for an unsaved album) is written with one page per exported spread (or single page), each page at the printed sheet size with trim included
- **AND** page images are stored JPEG-compressed at the chosen quality, the PDF title is the album name and its creator is "Spreadbook"

### Requirement: Spread range
The app SHALL let the user export "All spreads" or a "Spread range" of spread numbers separated by commas, semicolons or spaces, where each item is a number or an ascending range "a-b"; duplicates are merged and spreads are exported in album order.

#### Scenario: Mixed list and range
- **WHEN** the album has 10 spreads and the range is "1, 2, 5-7"
- **THEN** spreads 1, 2, 5, 6 and 7 are exported and the window reads "Exporting 5 spreads"

#### Scenario: Out-of-order and repeated items
- **WHEN** the range is "7 3 3-4"
- **THEN** spreads 3, 4 and 7 are exported, in that order

### Requirement: Range validation
The app SHALL reject a range containing a number outside 1 to the spread count, a descending range (such as "7-5"), a range with spaces around the hyphen, or any non-numeric text, showing in red "Use spread numbers from 1 to N, for example 1, 2, 5-7" and disabling Export for Print.

#### Scenario: Number too large
- **WHEN** the album has 8 spreads and the range is "1, 9"
- **THEN** the red message "Use spread numbers from 1 to 8, for example 1, 2, 5-7" is shown, the window reads "Exporting 0 spreads", and Export for Print is disabled

#### Scenario: Descending range
- **WHEN** the range is "7-5"
- **THEN** the range is invalid and the red message is shown

#### Scenario: Empty range
- **WHEN** Spread range is chosen and the field is empty
- **THEN** no error is shown but Export for Print stays disabled

### Requirement: File naming
The app SHALL name spread files "Spread-NN" by spread number (two digits, zero-padded), adding "-left-page" or "-right-page" for a first or last spread limited to a single page, and SHALL replace existing files of the same name in the folder.

#### Scenario: Full spreads
- **WHEN** spreads 1 and 12 are exported as JPG
- **THEN** the files are "Spread-01.jpg" and "Spread-12.jpg"

#### Scenario: Album starting with a single page
- **WHEN** the album starts with a single page and spread 1 is exported as spreads
- **THEN** it is written as "Spread-01-right-page.jpg" containing only the right page

### Requirement: Single-page export
The app SHALL, when "Export as single pages" is on, write each selected spread as separate left and right page files (one file for a first or last spread limited to one page), named "Page-NNN" with three-digit page numbers that count every page of the album as printed.

#### Scenario: Spreads split into pages
- **WHEN** an album of full spreads exports spreads 1-2 as single pages
- **THEN** the files are Page-001, Page-002, Page-003 and Page-004

#### Scenario: Page numbers follow the book
- **WHEN** the album starts with a single page and spread 3 is exported as single pages
- **THEN** its pages are named Page-004 and Page-005, because spread 1 is page 1 and spread 2 is pages 2-3

#### Scenario: Page size
- **WHEN** a page file is written
- **THEN** it is the page width plus the outer trim and the inside trim wide, and the full height with top and bottom trim

### Requirement: Print resolution, color profile and trim
The app SHALL render every file at (page width × 2 + outer trim × 2) × DPI by (page height + top/bottom trim × 2) × DPI pixels, rounded to whole pixels, in the album's color profile (sRGB, Adobe RGB (1998) or Display P3), tagged with the album's DPI, over the album's background color.

#### Scenario: Higher DPI
- **WHEN** a 12 × 12 in album with 0.125 in trim is exported at 600 DPI
- **THEN** each spread file is 14550 × 7350 px

#### Scenario: Color profile
- **WHEN** the album's color profile is Adobe RGB (1998)
- **THEN** exported files use the Adobe RGB (1998) color space

### Requirement: Photos extended into the trim
The app SHALL extend any frame that touches an edge of the spread over the trim on that side, and SHALL draw a spread's background photo over the whole spread including the trim, so no white shows after cutting.

#### Scenario: Full-bleed photo
- **WHEN** a frame touches the top and left edges of the spread
- **THEN** in the exported file the photo continues to the top and left edges of the file through the trim

#### Scenario: Frame inside the safe zone
- **WHEN** a frame does not touch any spread edge
- **THEN** it is exported at its exact position and size, offset by the trim

### Requirement: Per-photo design in the output
The app SHALL apply each photo's crop position and zoom, rotation, opacity, border width and color, corner radius, brightness, contrast and saturation (including black and white) in the exported files as shown in the editor, loading photos at the full resolution needed for their frame.

#### Scenario: Adjusted photo
- **WHEN** a photo has a 5° rotation, a 2 pt white border, rounded corners and saturation −100
- **THEN** the exported file shows it rotated (still covering its frame), black and white, with the rounded white border

#### Scenario: Missing photo file
- **WHEN** a photo's original file can no longer be found
- **THEN** that photo is left out of the exported file and the rest of the spread is still exported

### Requirement: Remembered export choices
The app SHALL remember the folder, format, JPG quality and single-pages choice for the next export once an export starts, and SHALL start each Export window with "All spreads" selected and an empty range.

#### Scenario: Next export
- **WHEN** the user exported as TIFF to a folder and later reopens the Export window
- **THEN** the same folder and TIFF are preselected and "All spreads" is chosen

### Requirement: Progress and completion
The app SHALL close the Export window when "Export for Print" is clicked, show a progress indicator "Exporting X%" while files are written, and on success show "Exported N spread(s)" (or "page(s)") and open the folder in Finder (or reveal the PDF in Finder).

#### Scenario: Successful export
- **WHEN** 12 spreads are exported as JPG without errors
- **THEN** the progress reaches 100%, the status reads "Exported 12 spreads." and the output folder opens in Finder

#### Scenario: Successful PDF export
- **WHEN** the export is a PDF
- **THEN** the PDF file is selected in a Finder window

#### Scenario: Cancel before export
- **WHEN** the user clicks Cancel or presses Escape in the Export window
- **THEN** the window closes and nothing is exported

### Requirement: Export errors
The app SHALL count spreads or pages that could not be rendered or written, and if any failed SHALL show the alert "N spread(s) could not be exported. Check that the folder can be written to." (with "page(s)" for single pages) instead of opening the folder.

#### Scenario: Folder not writable
- **WHEN** the chosen folder cannot be written to and 3 spreads are exported
- **THEN** the alert reads "3 spreads could not be exported. Check that the folder can be written to."

#### Scenario: PDF cannot be created
- **WHEN** the PDF file cannot be created
- **THEN** every selected spread counts as failed and the alert is shown
