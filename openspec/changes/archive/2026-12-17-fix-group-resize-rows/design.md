## Group resize along one axis

For each photo, `before` = longest chain of photos directly before it across one album gap, `after` = the same after it. With `n = before + after` gaps on its row, the photo scales by `f = (newExtent − n·gap) / (oldExtent − n·gap)` and its start moves to `newStart + before·gap + (start − oldStart − before·gap)·f`. The last photo of every row therefore ends at the new box edge, and neighbours stay one gap apart. A photo beside a grid (no gaps of its own) scales to span the whole box, matching the grid's outer edges.

## Verification

A test program built against the app sources, on a 24 × 12 in spread:
- Rows of 3, 4 and 4 photos: before the fix the right edge stopped at 23.8 in (refused at 24); after, every row ends at 24.000 for drags past the edge.
- Stretch down, shrink, left edge, top-left corner, bottom-right corner, and a big photo beside a 2×2 grid: no overlaps, every gap unchanged, every photo that touched a box edge still touches it.

In the app: 12 photos added by double-clicking a library selection; all 12 selected on the spread and stretched past all four edges: the outer photos sit exactly on the spread edges on every side.
