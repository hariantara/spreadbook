## MODIFIED Requirements

### Requirement: Delete key removes the selected photo
When a photo on the spread is selected and the user last clicked on the spread (not in the Photos panel), Delete or Forward Delete SHALL remove that photo from its spread, or remove the background when the background is selected. This SHALL work whether or not the Photo section of the side panel is open, and SHALL NOT act while the user is typing in a text field or a sheet is open.

#### Scenario: Delete a framed photo
- **WHEN** a framed photo is selected and the user presses Delete
- **THEN** the photo is removed from the spread and nothing is selected

#### Scenario: Delete the background
- **WHEN** the background photo is selected and the user presses Delete
- **THEN** the spread's background is removed

#### Scenario: Photo section collapsed
- **WHEN** the Photo section of the side panel is collapsed, a photo is selected and the user presses Delete
- **THEN** the photo is removed from the spread

#### Scenario: Typing in a field
- **WHEN** the user is editing a number in a field and presses Delete
- **THEN** a character is deleted and no photo is removed

