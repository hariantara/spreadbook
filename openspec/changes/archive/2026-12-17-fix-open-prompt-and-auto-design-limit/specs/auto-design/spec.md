## MODIFIED Requirements

### Requirement: No lone photo at the end
The app SHALL avoid leaving a single photo alone on the final spread when photos per spread is more than 2, by adding it to the spread before it. When that spread already holds 14 photos the app SHALL instead put one photo fewer on it, so the last spread holds two. No spread made by Auto Design SHALL hold more than 14 photos.

#### Scenario: One photo would be left over
- **WHEN** photos per spread is 3 and placing the next spread would leave exactly one photo
- **THEN** that photo is added to the current spread instead of starting a spread of its own

#### Scenario: Full spread with one photo left over
- **WHEN** photos per spread is 13, the next spread would hold 14 photos and exactly one photo would be left over
- **THEN** that spread holds 13 photos and the last spread holds 2
