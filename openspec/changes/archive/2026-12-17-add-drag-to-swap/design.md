## Context

A plain drag inside a photo already moves the crop, and ⌥-drag moves the frame. A new gesture had to fit next to those without a new modifier key that users would have to discover.

## Decisions

- **Leaving the frame switches to swap.** Cropping only makes sense inside the frame, so the moment the pointer leaves the frame is a clear signal. The crop is put back to where it was when the drag began, so a swap never also changes the crop.
- **Hit testing uses the spread's frames.** The drag reports its position in the spread's own coordinates and the topmost frame under the pointer, other than the source, is the target.
- **Frames stay put.** Swapping two photos of different shapes under an automatic layout would otherwise pick a new arrangement for the whole spread. When the frames would change, the current frames are kept as custom frames, so the two photos simply trade places. "Reset" brings back the automatic layout.
- **One undo step.** The undo snapshot is taken when the drag starts; the swap itself does not add another.
- **Resize handles.** The handle's drag gesture was attached after positioning, so its hit area covered the whole spread. Positioning last limits it to the handle.

## Risks / Trade-offs

- A swap under an automatic layout can leave the spread marked "Custom (edited)". This is intended: the user asked for these exact positions.
- Swapping between spreads is not supported; use "Move to Previous / Next Spread".
