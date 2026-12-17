## MODIFIED Requirements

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

