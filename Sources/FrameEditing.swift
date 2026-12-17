import Foundation
import CoreGraphics

struct FrameEdges: OptionSet, Hashable {
    let rawValue: Int
    static let left = FrameEdges(rawValue: 1)
    static let right = FrameEdges(rawValue: 2)
    static let top = FrameEdges(rawValue: 4)
    static let bottom = FrameEdges(rawValue: 8)
}

/// Manual resizing and moving of photo frames. All values are in inches.
enum FrameEditing {
    static let minSize: CGFloat = 0.5
    private static let matchTolerance: CGFloat = 0.03
    private static let snapTolerance: CGFloat = 0.12

    /// Resizes frame `index` by dragging `edges` by (dx, dy).
    /// When `linked` is on, photos on the other side of the gap (and photos lined up with this edge)
    /// move with it, so the spacing between photos stays the same.
    /// Returns nil if the result would make a frame too small or push it off the spread.
    static func resize(_ frames: [CGRect], index: Int, edges: FrameEdges, dx: CGFloat, dy: CGFloat,
                       settings s: AlbumSettings, linked: Bool) -> [CGRect]? {
        guard frames.indices.contains(index) else { return nil }
        var minX = frames.map(\.minX), maxX = frames.map(\.maxX)
        var minY = frames.map(\.minY), maxY = frames.map(\.maxY)
        let gap = CGFloat(s.effectiveGap)
        let spread = s.spreadSize
        let fold = spread.width / 2
        let target = frames[index]
        let crossesFold = target.minX < fold - 0.01 && target.maxX > fold + 0.01
        let samePage: (Int) -> Bool = { j in
            crossesFold || (frames[j].midX < fold) == (target.midX < fold)
        }
        let g = guides(s)

        if edges.contains(.left) || edges.contains(.right) {
            let high = edges.contains(.right)
            let x0 = high ? target.maxX : target.minX
            let lines = g.xs + otherEdges(frames, exclude: x0, gap: gap, \.minX, \.maxX)
            let x1 = snap(x0 + dx, to: lines)
            moveEdge(lo: &minX, hi: &maxX, perpLo: frames.map(\.minY), perpHi: frames.map(\.maxY),
                     originalLo: frames.map(\.minX), originalHi: frames.map(\.maxX),
                     index: index, high: high, from: x0, to: x1, gap: gap, linked: linked, samePage: samePage)
        }
        if edges.contains(.top) || edges.contains(.bottom) {
            let high = edges.contains(.bottom)
            let y0 = high ? target.maxY : target.minY
            let lines = g.ys + otherEdges(frames, exclude: y0, gap: gap, \.minY, \.maxY)
            let y1 = snap(y0 + dy, to: lines)
            moveEdge(lo: &minY, hi: &maxY, perpLo: frames.map(\.minX), perpHi: frames.map(\.maxX),
                     originalLo: frames.map(\.minY), originalHi: frames.map(\.maxY),
                     index: index, high: high, from: y0, to: y1, gap: gap, linked: linked, samePage: samePage)
        }

        var result: [CGRect] = []
        for j in frames.indices {
            let r = CGRect(x: minX[j], y: minY[j], width: maxX[j] - minX[j], height: maxY[j] - minY[j])
            guard r.width >= minSize, r.height >= minSize,
                  r.minX >= -0.001, r.minY >= -0.001,
                  r.maxX <= spread.width + 0.001, r.maxY <= spread.height + 0.001 else { return nil }
            result.append(r)
        }
        return result
    }

    /// Moves frame `index` by (dx, dy), snapping to margins, the fold and other photos.
    static func move(_ frames: [CGRect], index: Int, dx: CGFloat, dy: CGFloat, settings s: AlbumSettings) -> [CGRect] {
        guard frames.indices.contains(index) else { return frames }
        var f = frames[index].offsetBy(dx: dx, dy: dy)
        let g = guides(s)
        let others = frames.enumerated().filter { $0.offset != index }.map(\.element)
        let gap = CGFloat(s.effectiveGap)
        let xs = g.xs + others.flatMap { [$0.minX, $0.maxX, $0.minX - gap, $0.maxX + gap] }
        let ys = g.ys + others.flatMap { [$0.minY, $0.maxY, $0.minY - gap, $0.maxY + gap] }
        f.origin.x += snapOffset(lo: f.minX, hi: f.maxX, lines: xs)
        f.origin.y += snapOffset(lo: f.minY, hi: f.maxY, lines: ys)
        let spread = s.spreadSize
        f.origin.x = min(max(f.origin.x, 0), spread.width - f.width)
        f.origin.y = min(max(f.origin.y, 0), spread.height - f.height)
        var result = frames
        result[index] = f
        return result
    }

    /// Lines (x positions, y positions) that frame `index` lines up with: other photos' edges
    /// and centers, the safe zone and the fold. Shown as guides while dragging.
    static func alignmentLines(_ frames: [CGRect], index: Int, settings s: AlbumSettings) -> (xs: [CGFloat], ys: [CGFloat]) {
        guard frames.indices.contains(index) else { return ([], []) }
        let f = frames[index]
        let g = guides(s)
        let others = frames.enumerated().filter { $0.offset != index }.map(\.element)
        let candidateX = g.xs + others.flatMap { [$0.minX, $0.midX, $0.maxX] }
        let candidateY = g.ys + others.flatMap { [$0.minY, $0.midY, $0.maxY] }
        let tol: CGFloat = 0.02
        let xs = candidateX.filter { c in [f.minX, f.midX, f.maxX].contains { abs($0 - c) < tol } }
        let ys = candidateY.filter { c in [f.minY, f.midY, f.maxY].contains { abs($0 - c) < tol } }
        // Edges of the spread itself aren't interesting.
        let w = s.spreadSize.width, h = s.spreadSize.height
        return (Array(Set(xs.filter { $0 > tol && $0 < w - tol })), Array(Set(ys.filter { $0 > tol && $0 < h - tol })))
    }

    // MARK: - Groups

    /// The box around frames `indices`.
    static func bounds(_ frames: [CGRect], _ indices: [Int]) -> CGRect? {
        let rects = indices.filter { frames.indices.contains($0) }.map { frames[$0] }
        guard var box = rects.first else { return nil }
        for r in rects.dropFirst() { box = box.union(r) }
        return box
    }

    /// Resizes the group of frames `indices` by dragging `edges` of the box around them by (dx, dy).
    /// Every photo in the group grows or shrinks by the same factor while the gaps between them stay
    /// the same width, so the arrangement is kept. Edges snap to margins, the fold and other photos.
    /// With `keepAspect` (a corner handle with ⇧), the group keeps its proportions.
    /// Returns nil if a frame would become too small or leave the spread.
    static func resizeGroup(_ frames: [CGRect], indices: [Int], edges: FrameEdges, dx: CGFloat, dy: CGFloat,
                            settings s: AlbumSettings, keepAspect: Bool) -> [CGRect]? {
        let sel = indices.filter { frames.indices.contains($0) }
        guard let box = bounds(frames, sel), box.width > 0, box.height > 0 else { return nil }
        let gap = CGFloat(s.effectiveGap)
        let spread = s.spreadSize
        let g = guides(s)
        let others = frames.indices.filter { !sel.contains($0) }.map { frames[$0] }
        let xs = g.xs + others.flatMap { [$0.minX, $0.maxX, $0.minX - gap, $0.maxX + gap] }
        let ys = g.ys + others.flatMap { [$0.minY, $0.maxY, $0.minY - gap, $0.maxY + gap] }

        var minX = box.minX, maxX = box.maxX, minY = box.minY, maxY = box.maxY
        if edges.contains(.left) { minX = snap(min(max(box.minX + dx, 0), box.maxX - minSize), to: xs) }
        if edges.contains(.right) { maxX = snap(max(min(box.maxX + dx, spread.width), box.minX + minSize), to: xs) }
        if edges.contains(.top) { minY = snap(min(max(box.minY + dy, 0), box.maxY - minSize), to: ys) }
        if edges.contains(.bottom) { maxY = snap(max(min(box.maxY + dy, spread.height), box.minY + minSize), to: ys) }

        let horizontal = edges.contains(.left) || edges.contains(.right)
        let vertical = edges.contains(.top) || edges.contains(.bottom)
        if keepAspect, horizontal, vertical {
            // Follow the width; set the height from the box's proportions.
            let h = (maxX - minX) * box.height / box.width
            if edges.contains(.top) { minY = maxY - h } else { maxY = minY + h }
        }

        guard let xMap = axisMap(sel.map { frames[$0] }, lo: \.minX, hi: \.maxX,
                                 from: (box.minX, box.maxX), to: (minX, maxX), gap: gap),
              let yMap = axisMap(sel.map { frames[$0] }, lo: \.minY, hi: \.maxY,
                                 from: (box.minY, box.maxY), to: (minY, maxY), gap: gap) else { return nil }

        var result = frames
        for (n, i) in sel.enumerated() {
            let (x0, x1) = xMap[n], (y0, y1) = yMap[n]
            let r = CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
            guard r.width >= minSize, r.height >= minSize,
                  r.minX >= -0.001, r.minY >= -0.001,
                  r.maxX <= spread.width + 0.001, r.maxY <= spread.height + 0.001 else { return nil }
            result[i] = r
        }
        return result
    }

    /// Moves the group of frames `indices` together, snapping the box around them.
    static func moveGroup(_ frames: [CGRect], indices: [Int], dx: CGFloat, dy: CGFloat, settings s: AlbumSettings) -> [CGRect] {
        let sel = indices.filter { frames.indices.contains($0) }
        guard let box = bounds(frames, sel) else { return frames }
        let gap = CGFloat(s.effectiveGap)
        let g = guides(s)
        let others = frames.indices.filter { !sel.contains($0) }.map { frames[$0] }
        let xs = g.xs + others.flatMap { [$0.minX, $0.maxX, $0.minX - gap, $0.maxX + gap] }
        let ys = g.ys + others.flatMap { [$0.minY, $0.maxY, $0.minY - gap, $0.maxY + gap] }
        var moved = box.offsetBy(dx: dx, dy: dy)
        moved.origin.x += snapOffset(lo: moved.minX, hi: moved.maxX, lines: xs)
        moved.origin.y += snapOffset(lo: moved.minY, hi: moved.maxY, lines: ys)
        let spread = s.spreadSize
        moved.origin.x = min(max(moved.origin.x, 0), spread.width - moved.width)
        moved.origin.y = min(max(moved.origin.y, 0), spread.height - moved.height)
        let ox = moved.minX - box.minX, oy = moved.minY - box.minY
        var result = frames
        for i in sel { result[i] = frames[i].offsetBy(dx: ox, dy: oy) }
        return result
    }

    /// New (lo, hi) for each rect along one axis when the group's extent changes from `from` to `to`.
    /// The gaps between neighbouring photos keep their width. Each photo counts the gaps on its row
    /// before it and after it; the rest of that row scales so the row still runs from edge to edge of
    /// the new box. Rows with different numbers of photos therefore all end at the box's edge.
    private static func axisMap(_ rects: [CGRect], lo: KeyPath<CGRect, CGFloat>, hi: KeyPath<CGRect, CGFloat>,
                                from: (CGFloat, CGFloat), to: (CGFloat, CGFloat), gap: CGFloat) -> [(CGFloat, CGFloat)]? {
        let tol: CGFloat = 0.03
        let adjacent: (CGRect, CGRect) -> Bool = { a, b in    // b follows a across one gap
            gap > 0.001 && abs(b[keyPath: lo] - a[keyPath: hi] - gap) < tol
        }
        var before = Array(repeating: 0, count: rects.count)
        for i in rects.indices.sorted(by: { rects[$0][keyPath: lo] < rects[$1][keyPath: lo] }) {
            for j in rects.indices where j != i && rects[j][keyPath: hi] <= rects[i][keyPath: lo] + tol {
                before[i] = max(before[i], before[j] + (adjacent(rects[j], rects[i]) ? 1 : 0))
            }
        }
        var after = Array(repeating: 0, count: rects.count)
        for i in rects.indices.sorted(by: { rects[$0][keyPath: hi] > rects[$1][keyPath: hi] }) {
            for j in rects.indices where j != i && rects[j][keyPath: lo] >= rects[i][keyPath: hi] - tol {
                after[i] = max(after[i], after[j] + (adjacent(rects[i], rects[j]) ? 1 : 0))
            }
        }
        var result: [(CGFloat, CGFloat)] = []
        for i in rects.indices {
            let gaps = CGFloat(before[i] + after[i]) * gap
            let content = (from.1 - from.0) - gaps
            let newContent = (to.1 - to.0) - gaps
            guard content > 0.01, newContent > 0.01 else { return nil }
            let f = newContent / content
            let fixed = CGFloat(before[i]) * gap
            let a = to.0 + (rects[i][keyPath: lo] - from.0 - fixed) * f + fixed
            result.append((a, a + (rects[i][keyPath: hi] - rects[i][keyPath: lo]) * f))
        }
        return result
    }

    // MARK: - Helpers

    private static func moveEdge(lo: inout [CGFloat], hi: inout [CGFloat], perpLo: [CGFloat], perpHi: [CGFloat],
                                 originalLo: [CGFloat], originalHi: [CGFloat],
                                 index: Int, high: Bool, from x0: CGFloat, to x1: CGFloat,
                                 gap: CGFloat, linked: Bool, samePage: (Int) -> Bool) {
        if high { hi[index] = x1 } else { lo[index] = x1 }
        guard linked else { return }

        // The edge facing ours, across the gap.
        let facing = high ? x0 + gap : x0 - gap
        let overlaps: (Int) -> Bool = { j in
            max(perpLo[j], perpLo[index]) < min(perpHi[j], perpHi[index]) - 0.01
        }
        let hasNeighbor = originalLo.indices.contains { j in
            j != index && samePage(j) && overlaps(j)
                && abs((high ? originalLo[j] : originalHi[j]) - facing) < matchTolerance
        }
        guard hasNeighbor else { return }

        for j in originalLo.indices where j != index && samePage(j) {
            if high {
                if abs(originalHi[j] - x0) < matchTolerance { hi[j] = x1 }
                if abs(originalLo[j] - facing) < matchTolerance { lo[j] = x1 + gap }
            } else {
                if abs(originalLo[j] - x0) < matchTolerance { lo[j] = x1 }
                if abs(originalHi[j] - facing) < matchTolerance { hi[j] = x1 - gap }
            }
        }
    }

    static func guides(_ s: AlbumSettings) -> (xs: [CGFloat], ys: [CGFloat]) {
        let w = s.spreadSize.width, h = s.spreadSize.height
        let outer = CGFloat(s.safeOuter), tb = CGFloat(s.safeTopBottom), inside = CGFloat(s.insideMargin)
        let fold = w / 2
        return ([0, outer, fold - inside, fold, fold + inside, w - outer, w], [0, tb, h / 2, h - tb, h])
    }

    private static func otherEdges(_ frames: [CGRect], exclude x0: CGFloat, gap: CGFloat,
                                   _ lo: KeyPath<CGRect, CGFloat>, _ hi: KeyPath<CGRect, CGFloat>) -> [CGFloat] {
        frames.flatMap { [$0[keyPath: lo], $0[keyPath: hi]] }.filter {
            abs($0 - x0) > matchTolerance && abs($0 - (x0 + gap)) > matchTolerance && abs($0 - (x0 - gap)) > matchTolerance
        }
    }

    private static func snap(_ v: CGFloat, to lines: [CGFloat]) -> CGFloat {
        guard let best = lines.min(by: { abs($0 - v) < abs($1 - v) }), abs(best - v) < snapTolerance else { return v }
        return best
    }

    private static func snapOffset(lo: CGFloat, hi: CGFloat, lines: [CGFloat]) -> CGFloat {
        var best: CGFloat = 0
        var bestDist = snapTolerance
        for line in lines {
            for edge in [lo, hi] where abs(line - edge) < bestDist {
                bestDist = abs(line - edge)
                best = line - edge
            }
        }
        return best
    }
}
