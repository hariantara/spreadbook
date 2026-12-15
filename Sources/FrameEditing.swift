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
        let gap = CGFloat(s.gap)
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
        let gap = CGFloat(s.gap)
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

    private static func guides(_ s: AlbumSettings) -> (xs: [CGFloat], ys: [CGFloat]) {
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
