# project-files Specification

## Purpose
Keep the user's work safe and portable: saving and opening `.spreadbook` album projects, autosaving and restoring the last session, tracking unsaved changes in the window title, undo/redo, and remembering app-wide preferences between launches.

## Requirements
### Requirement: Album project file
The app SHALL save an album as a `.spreadbook` file containing the album settings, the photo list (with each photo's location on disk, pixel size, capture date and bin), the bins and every spread with its photos and design. The file SHALL refer to photos by their location on disk and SHALL not contain copies of the photos.

#### Scenario: Photos stay where they are
- **WHEN** the user saves an album with 200 photos
- **THEN** a `.spreadbook` file is written that refers to the 200 photo files without copying them

### Requirement: Save and Save As
File → Save (⌘S) SHALL write the album to its current file, or act like Save As when it has none. File → Save As… (⇧⌘S) SHALL ask for a location, suggesting the current file name or "My Album.spreadbook", and the album SHALL then belong to the chosen file. A successful save SHALL clear the edited mark and show "Saved <file name>."; a failed save SHALL show "Couldn't save the album: <reason>" and keep the edited mark.

#### Scenario: First save of a new album
- **WHEN** the user presses ⌘S on an untitled album
- **THEN** a save dialog suggests "My Album.spreadbook"
- **AND** after saving as "Wedding.spreadbook" the window title is "Wedding" and "Saved Wedding.spreadbook." is shown

#### Scenario: Saving again
- **WHEN** the album already has a file and the user presses ⌘S
- **THEN** the file is overwritten without a dialog

#### Scenario: Cancel the save dialog
- **WHEN** the user cancels the save dialog
- **THEN** nothing is written and the album stays marked as edited

### Requirement: Open an album
File → Open Album… (⌘O) SHALL let the user pick one `.spreadbook` file and SHALL replace the current album with it, select its first spread, mark it as not edited, and clear the undo and redo history. When the current album has unsaved changes the app SHALL first ask "Do you want to save the changes to “<name>”?" with Save, Don't Save and Cancel. When the file cannot be read the app SHALL show "Couldn't open the album: <reason>" and keep the current album.

#### Scenario: Open a saved album
- **WHEN** the user opens "Wedding.spreadbook"
- **THEN** its photos, bins, spreads and settings are shown, the first spread is selected and the title is "Wedding"
- **AND** Undo is unavailable

#### Scenario: Unsaved changes, Save
- **WHEN** the current album is edited and the user chooses Save in the prompt
- **THEN** the current album is saved (asking for a file name if it has none) and then the chosen album opens
- **AND** if the user cancels the file-name panel, the current album stays open

#### Scenario: Unsaved changes, Don't Save
- **WHEN** the current album is edited and the user chooses Don't Save
- **THEN** the chosen album opens and the changes are dropped

#### Scenario: Unsaved changes, Cancel
- **WHEN** the current album is edited and the user chooses Cancel
- **THEN** nothing is opened and the current album stays open, still edited, with its undo history

#### Scenario: Nothing to lose
- **WHEN** the current album has no unsaved changes, or has no photos and no spreads
- **THEN** the chosen album opens without a prompt

#### Scenario: Damaged file
- **WHEN** the chosen file is not a valid album
- **THEN** an alert starting "Couldn't open the album:" is shown and the current album stays open

### Requirement: Older album files
The app SHALL open album files written by earlier versions, using default values for anything missing. Files with a single margin value SHALL use it for all three safe-zone values, and files with a single bleed value SHALL use it for the left/right and top/bottom trim.

#### Scenario: Album from an early version
- **WHEN** the user opens an album file that has a margin of 0.4 in and a bleed of 0.1 in but no safe zone or trim fields
- **THEN** the album uses a 0.4 in safe zone on all sides and 0.1 in trim left/right and top/bottom

### Requirement: Missing photo files
When an opened album refers to photo files that no longer exist at their recorded location, the app SHALL show an alert "N photo(s) was/were not found at their original location. They will show a warning icon and be left out of the export." Missing photos SHALL show a warning icon instead of their image, and their frames SHALL be left empty in exported files.

#### Scenario: Photos moved to another drive
- **WHEN** the user opens an album and 3 of its photo files have been moved
- **THEN** the alert "3 photos were not found at their original location. …" is shown
- **AND** those 3 photos show a warning icon in the Photos panel

### Requirement: Window title and edited state
The window title SHALL be the album file's name without extension, or "Untitled Album" when the album has no file, followed by " — Edited" whenever the album has changes since it was last saved, opened or created. Any change to the album, including undo and redo, SHALL mark it as edited.

#### Scenario: Editing a saved album
- **WHEN** the user moves a photo in the saved album "Wedding"
- **THEN** the title becomes "Wedding — Edited"

#### Scenario: Undo after saving
- **WHEN** the user saves and then presses ⌘Z
- **THEN** the title shows " — Edited" again

### Requirement: Autosave and restore on launch
The app SHALL automatically store the current album, its file location and its edited state about 1 second after the last change, after every save, and when the app quits. On the next launch the app SHALL restore that album with its edited state, and SHALL reconnect it to its file when the file still exists. This store SHALL be kept per user on this Mac, separately for development builds. Closing the main window SHALL quit the app.

#### Scenario: Quit with unsaved changes
- **WHEN** the user edits an untitled album and quits the app
- **THEN** on the next launch the same album is shown with the title "Untitled Album — Edited"

#### Scenario: Album file deleted while the app was closed
- **WHEN** the restored album's file no longer exists on launch
- **THEN** the album contents are restored but it is treated as untitled, so ⌘S asks for a location

#### Scenario: Nothing to restore
- **WHEN** there is no autosaved album
- **THEN** the app starts with an empty album with default specifications

### Requirement: Undo and redo
The app SHALL provide Edit → Undo (⌘Z) and Redo (⇧⌘Z), each disabled when there is nothing to undo or redo. Undo SHALL cover the album's photos, bins, spreads, photo design and settings, with a continuous drag or slider adjustment counting as one step. Up to 100 steps SHALL be kept and a new change SHALL clear redo. Selection, zoom, tool and Photos panel filters SHALL not be undone. The history SHALL be cleared by opening an album and SHALL not survive a relaunch.

#### Scenario: Undo and redo a change
- **WHEN** the user deletes a spread, presses ⌘Z, then ⇧⌘Z
- **THEN** the spread comes back and is then deleted again

#### Scenario: New change clears redo
- **WHEN** the user undoes a change and then makes a different change
- **THEN** Redo is unavailable

#### Scenario: History limit
- **WHEN** the user makes 150 changes
- **THEN** only the last 100 can be undone

### Requirement: Remembered side panel sections
The app SHALL remember for each side panel section (Album Info, Album Preferences, Spread, Photo, Spread Grid, Tips) whether it is expanded or minimized, across albums and app launches. Sections SHALL be expanded by default, and clicking a section's title SHALL toggle it.

#### Scenario: Minimized section after relaunch
- **WHEN** the user minimizes Album Info and relaunches the app
- **THEN** Album Info is still minimized

### Requirement: App-wide libraries
Saved specification presets and the user's saved layout templates SHALL be stored once for the user on this Mac, outside any album file, so they are available in every album and survive opening or creating albums. Development builds SHALL keep these separate from the installed app.

#### Scenario: Template available in another album
- **WHEN** the user saves a layout as a template, then opens a different album
- **THEN** the template is offered for spreads with the same number of photos in that album
