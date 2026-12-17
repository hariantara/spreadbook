## ADDED Requirements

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

## MODIFIED Requirements

### Requirement: Album Preferences panel
The side panel SHALL show a collapsible "Album Preferences" section with the color profile, a "Fill the whole spread" switch and the units, and changing any of them SHALL apply to the album immediately as an undoable change.

#### Scenario: Change units from the side panel
- **WHEN** the user picks cm in Album Preferences
- **THEN** Album Info, rulers and length fields show centimeters right away
- **AND** ⌘Z switches back to the previous unit

