# photo-design Specification

## Purpose
Per-photo appearance inside its frame: choosing the crop, scale and rotation, styling with opacity, border and rounded corners, adjusting tone, and checking print resolution, with the same result on screen and in the exported files.

## Requirements
### Requirement: Photos always fill their frame
The app SHALL scale every photo so it covers its whole frame without empty space, cropping whatever does not fit, and SHALL show which part is visible according to the photo's focus point (horizontal and vertical, each from 0 to 1, centred by default). The same applies to a spread's background photo, whose frame is the whole spread.

#### Scenario: Horizontal photo in a square frame
- **WHEN** a horizontal photo is placed in a square frame with the default crop
- **THEN** the photo fills the frame top to bottom and the left and right sides are cropped equally

### Requirement: Crop by dragging inside the frame
The app SHALL let the user change the crop by dragging inside a photo on the spread with the select tool and no modifier key, the photo following the pointer within its frame and stopping when its edge reaches the frame's edge, only along directions in which the photo is larger than the frame. One drag SHALL be one undo step.

#### Scenario: Drag to recrop
- **WHEN** the user drags right inside a horizontal photo that is cropped at the sides
- **THEN** the photo moves right inside the frame, showing more of its left side

#### Scenario: Nothing to move along an axis
- **WHEN** the photo exactly fits the frame's height and the user drags up or down
- **THEN** the crop does not change vertically

#### Scenario: Pointer leaves the frame
- **WHEN** the pointer leaves the photo's frame during a crop drag
- **THEN** the drag turns into a swap and the crop returns to its value from before the drag (see spread-editing)

#### Scenario: Background photo crop
- **WHEN** the user drags on the spread's background photo
- **THEN** the background's crop changes and no swap is started

### Requirement: Crop preview in the Photo panel
The app SHALL show, in the Photo panel for the selected photo, the whole photo dimmed with the visible part shown at full strength inside an accent-colored box. Dragging in the preview SHALL move the box (and so the crop) in the direction of the drag, kept within the photo, as one undo step.

#### Scenario: Drag the crop box
- **WHEN** the user drags the box in the crop preview to the left
- **THEN** the box moves left and the frame on the spread shows a part further to the left of the photo

### Requirement: Scale
The app SHALL provide a Scale slider from 100% to 300% that enlarges the photo inside its frame beyond the size needed to fill it, keeping the focus point, and SHALL show the current value as a percentage.

#### Scenario: Zoom in on a photo
- **WHEN** the user sets Scale to 200%
- **THEN** the photo appears twice as large inside its frame and can be recropped in both directions

### Requirement: Angle
The app SHALL provide an Angle slider from −45° to 45° that rotates the photo clockwise (positive values) inside its frame, and SHALL enlarge the rotated photo automatically as needed so it still covers the whole frame without empty corners.

#### Scenario: Rotate a photo
- **WHEN** the user sets Angle to 10°
- **THEN** the photo is rotated 10° clockwise inside the frame and still fills the frame completely

### Requirement: Opacity
The app SHALL provide an Opacity slider from 0% to 100% that makes the photo, including its border, see-through so the spread background or background photo shows through.

#### Scenario: Half transparent
- **WHEN** the user sets Opacity to 50% on a photo over a background photo
- **THEN** the background photo shows through the framed photo and its border

### Requirement: Border width and color
The app SHALL provide a Border slider from 0 to 20 points (1 point = 1/72 inch on the printed page) that draws a border inside the edge of the frame, and SHALL show a Border color picker (no transparency) only while the border width is above 0. The default border color SHALL be black.

#### Scenario: Add a border
- **WHEN** the user sets Border to 6 pt
- **THEN** a black border 6/72 inch wide is drawn inside the frame's edge
- **AND** the Border color picker appears

#### Scenario: No border
- **WHEN** Border is 0 pt
- **THEN** no border is drawn and the Border color picker is hidden

### Requirement: Corner radius
The app SHALL provide a Radius slider from 0 to 60 points that rounds the corners of the photo and its border, limited to half of the frame's shorter side.

#### Scenario: Rounded corners
- **WHEN** the user sets Radius to 24 pt on a large frame
- **THEN** the photo's corners are rounded with a radius of 24/72 inch

#### Scenario: Radius larger than the frame allows
- **WHEN** the radius is larger than half the frame's shorter side
- **THEN** the corners are rounded with a radius of half the shorter side

### Requirement: Tone adjustments
The app SHALL provide Brightness, Contrast and Saturation sliders, each from −100 to 100 with 0 meaning unchanged, and a Black & White button that sets Saturation to −100, or back to 0 if it is already −100.

#### Scenario: Black and white
- **WHEN** the user clicks Black & White on a color photo
- **THEN** Saturation becomes −100 and the photo shows in black and white

#### Scenario: Toggle back to color
- **WHEN** Saturation is −100 and the user clicks Black & White
- **THEN** Saturation returns to 0 and the photo shows in color

### Requirement: Resetting design
The app SHALL offer Reset Crop in the context menu of every photo (framed or background), which recentres the focus point and sets Scale back to 100%, and a Reset All button in the Photo panel that restores the crop, scale, angle, opacity, border width and color, corner radius and tone to their defaults while keeping the photo.

#### Scenario: Reset Crop
- **WHEN** the user chooses Reset Crop on a photo that was recropped, scaled to 180% and rotated 5°
- **THEN** the crop is centred and Scale is 100%
- **AND** the 5° angle is kept

#### Scenario: Reset All
- **WHEN** the user clicks Reset All
- **THEN** the photo shows with a centred crop, 100% scale, 0° angle, 100% opacity, no border, square corners and no tone change

### Requirement: Slider changes are undoable
The app SHALL record one undo step for each slider drag in the Photo panel, and one step for each Black & White, Reset All, Reset Crop or border color change.

#### Scenario: Undo a slider drag
- **WHEN** the user drags the Contrast slider from 0 to 40 and then chooses Undo (⌘Z)
- **THEN** Contrast returns to 0 in one step

### Requirement: Print-resolution warning
The app SHALL show, in the Photo panel, the photo's file name, its size in pixels and its effective resolution as "N DPI when printed", computed from the photo's pixel width and how wide it is printed at the current frame size and Scale, and SHALL warn when the effective resolution is below 200 DPI.

#### Scenario: Low resolution
- **WHEN** a 1600 × 1067 pixel photo fills a 10 × 6 inch frame at 100% scale
- **THEN** the panel shows "160 DPI when printed" in orange with a warning icon
- **AND** its tooltip reads "This photo may look soft in print. Make its frame smaller or zoom out."

#### Scenario: Good resolution
- **WHEN** the effective resolution is 200 DPI or more
- **THEN** the DPI is shown with a check mark and the tooltip "Good print resolution."

#### Scenario: Background photo
- **WHEN** the selected photo is the spread's background
- **THEN** the DPI is computed with the whole spread as its frame and the panel also shows "Spread background"

#### Scenario: Enlarging lowers the resolution
- **WHEN** the user increases Scale on a photo
- **THEN** the DPI shown decreases accordingly

### Requirement: Design applied in the export
The app SHALL apply each photo's crop, scale, angle, opacity, border width and color, corner radius, brightness, contrast and saturation in the exported files so that they match what the editor shows, with border width and corner radius converted from points at the album's DPI.

#### Scenario: Black and white in the export
- **WHEN** a photo is set to Black & White and the album is exported
- **THEN** that photo appears in black and white in the exported file

#### Scenario: Border size in pixels
- **WHEN** a photo has a 6 pt border and the album is exported at 300 DPI
- **THEN** the border in the exported file is 25 pixels wide
