import Foundation
import CoreGraphics

/// Generates layouts for a set of photos on a spread.
/// Photos are arranged by recursively splitting the area side-by-side or stacked
/// (a "guillotine" layout), keeping photo order. Each candidate is scored by how much
/// the photos must be cropped and how uneven the sizes are; lower is better.
struct RearrangedLayout {
    let order: [Int]
    let frames: [CGRect]
}

enum LayoutEngine {
    struct Candidate {
        var frames: [CGRect]
        var score: Double
    }

    private indirect enum Tree {
        case leaf(Int, Double)
        case split(Bool, Tree, Tree, Double) // Bool: true = side by side, false = stacked

        var aspect: Double {
            switch self {
            case .leaf(_, let a): return a
            case .split(_, _, _, let a): return a
            }
        }

        static func join(_ sideBySide: Bool, _ l: Tree, _ r: Tree) -> Tree {
            let a = sideBySide ? l.aspect + r.aspect : 1 / (1 / l.aspect + 1 / r.aspect)
            return .split(sideBySide, l, r, a)
        }
    }

    /// Returns up to `limit` distinct layouts, best first. Each layout has one frame per aspect, in order.
    /// Coordinates are in inches with the origin at the spread's top-left corner.
    static func layouts(aspects: [Double], settings s: AlbumSettings, mode: PageMode, limit: Int = 60) -> [[CGRect]] {
        let n = aspects.count
        guard n > 0 else { return [] }
        let W = Double(s.spreadSize.width), H = Double(s.spreadSize.height)
        let pageW = W / 2
        let cap = min(pageW, H) / 3
        // Edge to edge: no margins, no gaps, and only layouts that fill their area.
        let fill = s.fillSpread
        let outer = fill ? 0 : min(s.safeOuter, cap), tb = fill ? 0 : min(s.safeTopBottom, cap)
        let inside = fill ? 0 : min(s.insideMargin, cap)
        let gap = fill ? 0 : s.gap, avoidGutter = s.avoidGutter
        func block(_ a: [Double], in r: CGRect, gap: Double, limit: Int = 12) -> [Candidate] {
            LayoutEngine.block(a, in: r, gap: gap, limit: limit, fillOnly: fill)
        }
        let full = CGRect(x: outer, y: tb, width: W - 2 * outer, height: H - 2 * tb)
        let left = CGRect(x: outer, y: tb, width: pageW - outer - inside, height: H - 2 * tb)
        let right = CGRect(x: pageW + inside, y: tb, width: pageW - outer - inside, height: H - 2 * tb)

        var all: [Candidate] = []
        func add(_ cands: [Candidate], _ penalty: Double) {
            all += cands.map { Candidate(frames: $0.frames, score: $0.score + penalty) }
        }

        switch mode {
        case .left: add(block(aspects, in: left, gap: gap, limit: limit), 0)
        case .right: add(block(aspects, in: right, gap: gap, limit: limit), 0)
        case .full: add(block(aspects, in: full, gap: gap, limit: limit), 0)
        case .both, .auto:
            if mode == .auto && (!avoidGutter || n == 1) {
                // One photo filling the whole spread is the only way to leave no white space.
                add(block(aspects, in: full, gap: gap), avoidGutter && !(fill && n == 1) ? 0.6 : 0)
            }
            if n == 1 && fill && mode == .auto {
                // Skip one-page layouts: they leave the other page empty.
            } else if n == 1 {
                add(block(aspects, in: right, gap: gap), 0.05)
                add(block(aspects, in: left, gap: gap), 0.1)
            } else {
                // Split the photos between the pages, keeping the split roughly balanced.
                let ks: [Int] = n >= 6
                    ? Array(max(1, n / 2 - 2)...min(n - 1, (n + 1) / 2 + 2))
                    : Array(1..<n)
                for k in ks {
                    let l = block(Array(aspects[0..<k]), in: left, gap: gap).prefix(6)
                    let r = block(Array(aspects[k...]), in: right, gap: gap).prefix(6)
                    let balance = Double(abs(k - (n - k))) * 0.12
                    for a in l {
                        for b in r {
                            all.append(Candidate(frames: a.frames + b.frames, score: (a.score + b.score) / 2 + balance))
                        }
                    }
                }
            }
        }

        all.sort { $0.score < $1.score }
        var seen = Set<String>()
        var result: [[CGRect]] = []
        for c in all {
            let key = c.frames.map {
                "\(Int(($0.minX * 10).rounded())),\(Int(($0.minY * 10).rounded())),\(Int(($0.width * 10).rounded())),\(Int(($0.height * 10).rounded()))"
            }.joined(separator: ";")
            if seen.insert(key).inserted {
                result.append(c.frames)
                if result.count >= limit { break }
            }
        }
        return result
    }

    /// Layouts that put the photos in a different order (grouping similar shapes) to find better fits.
    /// Each result's `order[k]` is the index of the photo that goes in frame `k`.
    static func rearrangedLayouts(aspects: [Double], settings s: AlbumSettings, mode: PageMode,
                                  limit: Int = 40) -> [RearrangedLayout] {
        let n = aspects.count
        guard n >= 3 else { return [] }
        let idx = Array(0..<n)
        let wide = idx.filter { aspects[$0] >= 1 }, tall = idx.filter { aspects[$0] < 1 }
        // Reordering only helps when there are both horizontal and vertical photos.
        guard !wide.isEmpty, !tall.isEmpty else { return [] }
        let halfWide = wide.count / 2
        var orders: [[Int]] = [
            idx.sorted { aspects[$0] > aspects[$1] },
            idx.sorted { aspects[$0] < aspects[$1] },
            Array(wide.prefix(halfWide)) + tall + Array(wide.dropFirst(halfWide)),
            Array(tall.prefix(tall.count / 2)) + wide + Array(tall.dropFirst(tall.count / 2)),
        ]
        var interleaved: [Int] = []
        for k in 0..<max(wide.count, tall.count) {
            if k < wide.count { interleaved.append(wide[k]) }
            if k < tall.count { interleaved.append(tall[k]) }
        }
        orders.append(interleaved)

        var seenOrders = Set<[Int]>([idx])
        var perOrder: [[RearrangedLayout]] = []
        for order in orders where seenOrders.insert(order).inserted {
            let frames = layouts(aspects: order.map { aspects[$0] }, settings: s, mode: mode, limit: 15)
            perOrder.append(frames.map { RearrangedLayout(order: order, frames: $0) })
        }
        // Take turns between orderings so the row shows variety.
        var result: [RearrangedLayout] = []
        var seenFrames = Set<String>()
        var round = 0
        while result.count < limit && perOrder.contains(where: { round < $0.count }) {
            for list in perOrder where round < list.count {
                let item = list[round]
                if seenFrames.insert(frameKey(item.frames)).inserted { result.append(item) }
            }
            round += 1
        }
        return Array(result.prefix(limit))
    }

    /// Layouts for a spread with a background photo: the photos go in a strip or band along an
    /// edge, leaving most of the background visible.
    static func backgroundLayouts(aspects: [Double], settings s: AlbumSettings, limit: Int = 40) -> [[CGRect]] {
        let n = aspects.count
        guard n > 0 else { return [] }
        let W = Double(s.spreadSize.width), H = Double(s.spreadSize.height)
        let pageW = W / 2
        let cap = min(pageW, H) / 3
        let outer = min(s.safeOuter, cap), tb = min(s.safeTopBottom, cap), inside = min(s.insideMargin, cap)
        let innerH = H - 2 * tb
        let pageInnerW = pageW - outer - inside
        let gap = s.gap

        var all: [Candidate] = []
        // Many photos need bigger areas, and fewer variations keep this fast.
        let fractions: [Double] = n <= 6 ? [0.3, 0.45, 0.6] : n <= 9 ? [0.45, 0.6] : [0.6]
        for f in fractions {
            let stripW = pageInnerW * f
            let bandH = innerH * f * 0.8
            let regions: [(CGRect, Double)] = [
                (CGRect(x: outer, y: tb, width: stripW, height: innerH), 0),                        // left edge
                (CGRect(x: W - outer - stripW, y: tb, width: stripW, height: innerH), 0),           // right edge
                (CGRect(x: pageW - inside - stripW, y: tb, width: stripW, height: innerH), 0.15),   // left page, by the fold
                (CGRect(x: outer, y: H - tb - bandH, width: W - 2 * outer, height: bandH), 0.05),   // bottom band
                (CGRect(x: outer, y: tb, width: W - 2 * outer, height: bandH), 0.1),                // top band
                (CGRect(x: pageW + inside, y: H - tb - bandH, width: pageInnerW, height: bandH), 0.1), // right page bottom
            ]
            for (rect, penalty) in (n <= 9 ? regions : Array(regions.prefix(4))) {
                all += block(aspects, in: rect, gap: gap, limit: 3).prefix(3)
                    .map { Candidate(frames: $0.frames, score: $0.score + penalty) }
            }
            // Photos split between strips on both outer edges.
            if n >= 2 {
                let k = n / 2
                let l = block(Array(aspects[0..<k]), in: CGRect(x: outer, y: tb, width: stripW, height: innerH), gap: gap, limit: 2).prefix(2)
                let r = block(Array(aspects[k...]), in: CGRect(x: W - outer - stripW, y: tb, width: stripW, height: innerH), gap: gap, limit: 2).prefix(2)
                for a in l { for b in r { all.append(Candidate(frames: a.frames + b.frames, score: (a.score + b.score) / 2 + 0.05)) } }
            }
        }
        all.sort { $0.score < $1.score }
        var seen = Set<String>()
        var result: [[CGRect]] = []
        for c in all where seen.insert(frameKey(c.frames)).inserted {
            result.append(c.frames)
            if result.count >= limit { break }
        }
        return result
    }

    static func sameFrames(_ a: [CGRect], _ b: [CGRect]) -> Bool {
        a.count == b.count && zip(a, b).allSatisfy {
            abs($0.minX - $1.minX) < 0.01 && abs($0.minY - $1.minY) < 0.01
                && abs($0.width - $1.width) < 0.01 && abs($0.height - $1.height) < 0.01
        }
    }

    private static func frameKey(_ frames: [CGRect]) -> String {
        frames.map { "\(Int(($0.minX * 10).rounded())),\(Int(($0.minY * 10).rounded())),\(Int(($0.width * 10).rounded())),\(Int(($0.height * 10).rounded()))" }
            .joined(separator: ";")
    }

    /// Lays out photos to fill a single rectangle.
    private static func block(_ aspects: [Double], in rect: CGRect, gap: Double, limit: Int = 12,
                              fillOnly: Bool = false) -> [Candidate] {
        let n = aspects.count
        guard n > 0, rect.width > 0, rect.height > 0 else { return [] }
        var trees: [Tree]
        if n <= 6 {
            var memo: [Int: [Tree]] = [:]
            trees = allTrees(aspects, 0, n, &memo)
        } else {
            trees = rowAndColumnTrees(aspects, maxPerGroup: 5)
            trees += heroTrees(aspects)
        }
        // Each arrangement is tried filling the whole area (crops photos), fitted inside it with
        // white space around (no cropping), and halfway between the two.
        let rectAspect = Double(rect.width / rect.height)
        var cands: [Candidate] = []
        cands.reserveCapacity(trees.count * 3)
        for t in trees {
            for blend in fillOnly ? [0.0] : [0.0, 0.5, 1.0] {
                let boxAspect = pow(t.aspect, blend) * pow(rectAspect, 1 - blend)
                var box = rect
                if boxAspect > rectAspect {
                    box.size.height = rect.width / boxAspect
                    box.origin.y = rect.midY - box.height / 2
                } else {
                    box.size.width = rect.height * boxAspect
                    box.origin.x = rect.midX - box.width / 2
                }
                var frames = Array(repeating: CGRect.zero, count: n)
                place(t, in: box, gap: gap, frames: &frames)
                let emptySpace = 1 - Double((box.width * box.height) / (rect.width * rect.height))
                cands.append(Candidate(frames: frames, score: score(frames, aspects, rect) + 0.8 * emptySpace))
            }
        }
        cands.sort { $0.score < $1.score }
        return Array(cands.prefix(limit * 2))
    }

    private static func allTrees(_ a: [Double], _ lo: Int, _ hi: Int, _ memo: inout [Int: [Tree]]) -> [Tree] {
        let key = lo * 64 + hi
        if let t = memo[key] { return t }
        var out: [Tree] = []
        if hi - lo == 1 {
            out = [.leaf(lo, a[lo])]
        } else {
            for k in (lo + 1)..<hi {
                let ls = allTrees(a, lo, k, &memo)
                let rs = allTrees(a, k, hi, &memo)
                for l in ls {
                    for r in rs {
                        out.append(.join(true, l, r))
                        out.append(.join(false, l, r))
                    }
                }
            }
        }
        memo[key] = out
        return out
    }

    private static func chain(_ a: [Double], _ idx: Range<Int>, _ sideBySide: Bool) -> Tree {
        var t: Tree = .leaf(idx.lowerBound, a[idx.lowerBound])
        for i in idx.dropFirst() { t = .join(sideBySide, t, .leaf(i, a[i])) }
        return t
    }

    /// All ways to cut the ordered photos into rows (or columns) of at most `maxPerGroup` photos.
    private static func rowAndColumnTrees(_ a: [Double], maxPerGroup: Int) -> [Tree] {
        let n = a.count
        var out: [Tree] = []
        for mask in 0..<(1 << (n - 1)) {
            var groups: [Range<Int>] = []
            var start = 0
            for i in 1..<n where mask & (1 << (i - 1)) != 0 {
                groups.append(start..<i)
                start = i
            }
            groups.append(start..<n)
            if groups.contains(where: { $0.count > maxPerGroup }) { continue }
            for rows in [true, false] {
                var t: Tree?
                for g in groups {
                    let gt = chain(a, g, rows)
                    t = t.map { .join(!rows, $0, gt) } ?? gt
                }
                if let t { out.append(t) }
            }
        }
        return out
    }

    /// Photos in `range` arranged in rows of `perRow` (or columns, when `rows` is false).
    private static func gridTree(_ a: [Double], _ range: Range<Int>, perRow: Int, rows: Bool = true) -> Tree {
        var t: Tree?
        var i = range.lowerBound
        while i < range.upperBound {
            let line = chain(a, i..<min(i + perRow, range.upperBound), rows)
            t = t.map { .join(!rows, $0, line) } ?? line
            i += perRow
        }
        return t!
    }

    /// One large photo (first or last) next to, above or below a grid of the others.
    private static func heroTrees(_ a: [Double]) -> [Tree] {
        let n = a.count
        guard n >= 4 else { return [] }
        var out: [Tree] = []
        for perRow in 1...4 {
            for rows in [true, false] {
                let restAfter = gridTree(a, 1..<n, perRow: perRow, rows: rows)
                let restBefore = gridTree(a, 0..<(n - 1), perRow: perRow, rows: rows)
                let first: Tree = .leaf(0, a[0])
                let last: Tree = .leaf(n - 1, a[n - 1])
                for sideBySide in [true, false] {
                    out.append(.join(sideBySide, first, restAfter))
                    out.append(.join(sideBySide, restBefore, last))
                }
            }
        }
        return out
    }

    private static func place(_ t: Tree, in r: CGRect, gap: Double, frames: inout [CGRect]) {
        switch t {
        case .leaf(let i, _):
            frames[i] = r
        case .split(let sideBySide, let l, let rt, _):
            if sideBySide {
                let avail = max(Double(r.width) - gap, 0)
                let w1 = avail * l.aspect / (l.aspect + rt.aspect)
                place(l, in: CGRect(x: r.minX, y: r.minY, width: w1, height: r.height), gap: gap, frames: &frames)
                place(rt, in: CGRect(x: r.minX + w1 + gap, y: r.minY, width: avail - w1, height: r.height), gap: gap, frames: &frames)
            } else {
                let avail = max(Double(r.height) - gap, 0)
                let il = 1 / l.aspect, ir = 1 / rt.aspect
                let h1 = avail * il / (il + ir)
                place(l, in: CGRect(x: r.minX, y: r.minY, width: r.width, height: h1), gap: gap, frames: &frames)
                place(rt, in: CGRect(x: r.minX, y: r.minY + h1 + gap, width: r.width, height: avail - h1), gap: gap, frames: &frames)
            }
        }
    }

    private static func score(_ frames: [CGRect], _ aspects: [Double], _ rect: CGRect) -> Double {
        var crop = 0.0
        var penalty = 0.0
        var logAreas: [Double] = []
        let minSide = Double(min(rect.width, rect.height)) * 0.14
        for (f, a) in zip(frames, aspects) {
            guard f.width > 0.05, f.height > 0.05 else { penalty += 10; continue }
            crop += abs(log(Double(f.width / f.height) / a))
            logAreas.append(log(Double(f.width * f.height)))
            if Double(min(f.width, f.height)) < minSide { penalty += 0.5 }
        }
        let count = Double(max(logAreas.count, 1))
        let mean = logAreas.reduce(0, +) / count
        let variance = logAreas.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / count
        return crop / Double(aspects.count) + 0.08 * variance.squareRoot() + penalty
    }
}
