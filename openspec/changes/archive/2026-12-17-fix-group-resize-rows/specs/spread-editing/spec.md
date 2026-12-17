## MODIFIED Requirements

### Requirement: Resize a group of photos together
When several photos are selected, the box around them SHALL have eight handles. Dragging a handle SHALL resize the whole group: the gaps between photos SHALL keep their width, each row SHALL still run from edge to edge of the box, and the photos SHALL grow or shrink so the arrangement stays the same. Box edges SHALL snap to guides and other photos and stay on the spread; ⇧ on a corner SHALL keep the group's proportions. Each resize SHALL be one undo step.

#### Scenario: Stretch to fill the page
- **WHEN** two side-by-side photos with a 0.15 in gap are selected and the user drags the top handle up to the safe zone
- **THEN** both photos get taller by the same amount and the gap between them is still 0.15 in

#### Scenario: Rows with different numbers of photos
- **WHEN** the group has a row of 3 photos and rows of 4 photos and the user drags the right handle to the edge of the spread
- **THEN** every row ends exactly at the edge of the spread, with no white strip, and every gap keeps its width

#### Scenario: Too small
- **WHEN** the user drags a handle so far that a photo would be under 0.5 in
- **THEN** the group stops at its last valid size

