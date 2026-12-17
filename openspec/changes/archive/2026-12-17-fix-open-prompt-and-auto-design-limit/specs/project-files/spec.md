## MODIFIED Requirements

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
