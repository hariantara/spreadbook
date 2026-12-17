# photo-library Specification

## Purpose
Bring photos into an album and keep them organised in the Photos panel: importing files and folders, showing which photos are used, grouping them into bins per imported folder, and handing photos to the spread editor.

## Requirements
### Requirement: Import photos and folders
The app SHALL let the user import photos by choosing files and folders in an Import dialog (Import toolbar button, the "Import Photos…" button in an empty Photos panel, or File → Import Photos… with ⇧⌘I) or by dropping files and folders from Finder onto the Photos panel. Folders SHALL be searched recursively, skipping hidden files and the contents of packages.

#### Scenario: Import a folder with subfolders
- **WHEN** the user drops a folder that contains photos in nested subfolders onto the Photos panel
- **THEN** every supported photo in the folder and its subfolders is added to the album
- **AND** hidden files are ignored

#### Scenario: Import from the menu
- **WHEN** the user presses ⇧⌘I and chooses several files and folders in the dialog
- **THEN** the supported photos among them are added to the album

#### Scenario: Progress while reading
- **WHEN** an import is running
- **THEN** a "Reading photos…" indicator is shown at the bottom of the window until the photos have been read

### Requirement: Supported photo formats
The app SHALL import files with the extensions jpg, jpeg, png, heic, heif, tif, tiff and webp, and the RAW extensions dng, cr2, cr3, nef, nrw, arw, raf, orf, rw2, pef and srw (case-insensitive). Files with other extensions, and files whose image size cannot be read, SHALL be skipped silently.

#### Scenario: RAW and JPEG together
- **WHEN** the user imports a folder containing `IMG_1.CR3`, `IMG_2.jpg` and `notes.txt`
- **THEN** `IMG_1.CR3` and `IMG_2.jpg` are added
- **AND** `notes.txt` is ignored without an error

#### Scenario: Unreadable image file
- **WHEN** a file has a supported extension but its image cannot be read
- **THEN** that file is left out and the other photos are still imported

### Requirement: Photo orientation and size
The app SHALL record each photo's pixel size as it is displayed, so a photo whose camera orientation turns it by 90 degrees is treated as having its width and height swapped.

#### Scenario: Portrait photo shot with a rotated camera
- **WHEN** a 6000 × 4000 px file carries an orientation that displays it upright as portrait
- **THEN** the photo is treated as 4000 × 6000 px for layouts, print-resolution and the horizontal/vertical counts

### Requirement: Chronological order by capture time
The app SHALL keep all photos in the library sorted by capture time, using the EXIF original capture date and, when a photo has none, the file's creation date. Photos with a date SHALL come before photos without one, and photos with equal or no dates SHALL be ordered by file name in natural (Finder-like) order. The whole library SHALL be re-sorted after every import.

#### Scenario: Two cameras imported separately
- **WHEN** the user imports a folder from camera A and then a folder from camera B whose shots interleave in time
- **THEN** the Photos panel under All shows the photos of both folders interleaved in capture-time order

#### Scenario: Same timestamp
- **WHEN** `IMG_2.jpg` and `IMG_10.jpg` have the same capture time
- **THEN** `IMG_2.jpg` is listed before `IMG_10.jpg`

### Requirement: Duplicate files are not imported twice
The app SHALL skip any file whose location on disk is already in the album, and SHALL add a file only once when it appears more than once in the same import. When nothing new is found the app SHALL show "No new photos found." and SHALL select the bin of a dropped folder that already has a bin.

#### Scenario: Re-importing the same folder
- **WHEN** the user drops a folder that was already imported and contains no new files
- **THEN** no photos are added
- **AND** the status "No new photos found." is shown
- **AND** that folder's bin becomes the selected bin

#### Scenario: Folder with new files added since the last import
- **WHEN** the user imports a folder again after adding two new photos to it on disk
- **THEN** only the two new photos are added, into the folder's existing bin

### Requirement: Import confirmation message
After an import that adds photos the app SHALL show a temporary status message with the number of photos added and where they went: "Imported N photo(s) into “Bin name”." when all went into one bin, or "Imported N photo(s) into K bins." otherwise. Status messages SHALL disappear after about 4 seconds.

#### Scenario: Single folder import
- **WHEN** 120 photos are imported from a folder named `Ceremony`
- **THEN** the status "Imported 120 photos into “Ceremony”." is shown

### Requirement: Bins per imported folder
The app SHALL group photos into bins. Each folder the user imports SHALL become a bin named after the folder; photos in its subfolders belong to that folder's bin (to the innermost imported folder when imported folders are nested). Photos imported as loose files SHALL go into a bin for the folder that directly contains them. A folder that already has a bin SHALL reuse it. When a new bin's name is already taken, the app SHALL add a number (" 2", " 3", …) to keep names unique.

#### Scenario: Two folders dropped together
- **WHEN** the user drops folders `Ceremony` and `Reception` at once
- **THEN** two bins "Ceremony" and "Reception" are created holding their own photos

#### Scenario: Loose files
- **WHEN** the user imports three files picked from `~/Pictures/Party`
- **THEN** they are placed in a bin named "Party"

#### Scenario: Same folder name in different places
- **WHEN** a bin "Day 1" exists and the user imports another folder also named `Day 1` from a different location
- **THEN** the new bin is named "Day 1 2"

### Requirement: Bin bar and filtering
When the album has at least one bin, the Photos panel SHALL show a sideways-scrolling "Bins" bar with an "All" chip and one chip per bin in the order added, each with its photo count; hovering a bin chip SHALL show its folder path. Clicking a bin chip SHALL show only its photos and "All" SHALL show every photo. After an import that added photos to exactly one bin, that bin SHALL be selected; after an import into several bins, "All" SHALL be selected.

#### Scenario: Viewing one bin
- **WHEN** the user clicks the "Reception 85" chip
- **THEN** only the 85 photos of the Reception bin are shown in the panel

#### Scenario: Import selects the new bin
- **WHEN** the user imports a single folder
- **THEN** that folder's bin is selected and only its photos are shown

#### Scenario: No bins
- **WHEN** the album has no bins
- **THEN** the Bins bar is not shown

### Requirement: Rename, reveal and remove a bin
Right-clicking a bin chip SHALL offer "Rename…", "Show in Finder" and "Remove Bin…". Rename SHALL prefill the current name, trim surrounding spaces and ignore an empty name. Show in Finder SHALL reveal the bin's folder. Remove SHALL ask "Remove “Name” from the album?", explaining that files on disk are not touched and ⌘Z undoes it; "Remove Bin and Its Photos" SHALL remove the bin, its photos, and every use of them on spreads, including backgrounds. Rename and remove SHALL be undoable.

#### Scenario: Rename a bin
- **WHEN** the user chooses Rename… on bin "DCIM", types "  Getting Ready " and confirms
- **THEN** the bin is named "Getting Ready"

#### Scenario: Remove a bin whose photos are on spreads
- **WHEN** the user removes bin "Reception" and confirms
- **THEN** the bin and all its photos disappear from the Photos panel
- **AND** those photos are removed from every spread, leaving any spread that held only those photos empty
- **AND** the photo files on disk are unchanged
- **AND** if that bin was selected, the panel shows All

#### Scenario: Undo removal
- **WHEN** the user presses ⌘Z right after removing a bin
- **THEN** the bin, its photos and their places on spreads come back

#### Scenario: Cancel removal
- **WHEN** the user dismisses the confirmation without confirming
- **THEN** nothing is removed

### Requirement: Albums made before bins
The app SHALL open albums that have no bin information. Their photos SHALL belong to no bin, appear only under All, and the Bins bar SHALL stay hidden until a folder is imported.

#### Scenario: Importing into an older album
- **WHEN** the user opens an album saved before bins existed and imports a folder
- **THEN** a bin is created for the new folder only
- **AND** the older photos are listed under All but not in any bin

### Requirement: Photos panel listing and All / Unused filter
The Photos panel SHALL show a header "Photos" with "U of T unused" (when the album has photos), an All / Unused switch, and a grid of square, cropped thumbnails in library order. Unused SHALL show only photos not on any spread (in a frame or as a background), combined with the selected bin. An empty album SHALL show "Drop photos or folders here" and an "Import Photos…" button. The switch and selected bin SHALL not be saved with the album.

#### Scenario: Unused filter inside a bin
- **WHEN** a bin is selected and the user switches to Unused
- **THEN** only that bin's photos that are not on any spread are shown

#### Scenario: Empty album
- **WHEN** the album has no photos
- **THEN** the panel shows "Drop photos or folders here" and an "Import Photos…" button

### Requirement: Usage marks and thumbnails
A photo used anywhere in the album (in a frame or as a spread background) SHALL be shown dimmed with a checkmark badge in its top-right corner; an unused photo SHALL be shown at full strength without a badge. Hovering a thumbnail SHALL show the file name. RAW thumbnails SHALL be taken from the file's embedded preview for speed. A thumbnail that cannot be loaded (for example a missing file) SHALL show a warning-triangle placeholder.

#### Scenario: Photo placed on a spread
- **WHEN** a photo is placed on any spread
- **THEN** its thumbnail in the Photos panel turns dimmed with a checkmark
- **AND** the "unused" count in the header decreases by one

#### Scenario: Photo file moved away
- **WHEN** a photo's file no longer exists at its recorded location
- **THEN** its thumbnail shows a warning triangle instead of the image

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

### Requirement: Remove a single photo from the album
Choosing "Remove from Album" on a thumbnail SHALL remove the photo from the library and from every spread, including as a spread background, without asking for confirmation and without touching the file on disk. The removal SHALL be undoable.

#### Scenario: Remove a placed photo
- **WHEN** the user removes a photo that is on spread 2
- **THEN** it disappears from the Photos panel and from spread 2
- **AND** ⌘Z restores it in both places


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
