import SwiftUI

struct SpreadEditorView: View {
    @Environment(AlbumStore.self) private var store
    @State private var pinchStart: CGFloat?
    @State private var editorFrame: CGRect = .zero
    @State private var scrollMonitor: Any?
    @State private var clickMonitor: Any?
    /// How far the zoomed spread may be panned each way, from the last layout.
    @State private var panLimit: CGSize = .zero
    @State private var keyMonitor: Any?
    @State private var swipeMonitor: Any?
    /// Horizontal distance of a two-finger trackpad swipe in progress, when not zoomed in.
    @State private var swipeAccumulated: CGFloat = 0
    @State private var swipeFired = false
    /// When the mouse wheel last changed spread, so one flick of the wheel moves one spread.
    @State private var lastWheelSwitch = Date.distantPast
    /// Live horizontal offset while dragging with the hand tool at fit, so the pages follow the hand.
    @State private var handSwipeDX: CGFloat = 0
    @State private var handPanStart: CGSize?
    @State private var handDragging = false

    /// A point in the editor, measured from where the spread is centered when not panned.
    private func anchor(_ p: CGPoint) -> CGSize {
        CGSize(width: p.x - editorFrame.width / 2, height: p.y - (editorFrame.height / 2 + 8))
    }

    /// Scrolling (two fingers on the trackpad, or the mouse wheel) pans a zoomed spread.
    private func installScrollMonitor() {
        guard scrollMonitor == nil else { return }
        scrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
            guard let window = event.window, window.attachedSheet == nil,
                  let content = window.contentView else { return event }
            let p = event.locationInWindow
            let point = CGPoint(x: p.x, y: content.bounds.height - p.y)
            guard editorFrame.contains(point) else { return event }
            if store.canvasZoom <= 1.001 {
                // Trackpads (and Magic Mouse) send gesture phases; a scroll wheel doesn't.
                if event.phase.isEmpty && event.momentumPhase.isEmpty {
                    // Mouse wheel: roll down (or right) for the next spread, up (or left) for the previous one.
                    let d = abs(event.scrollingDeltaY) >= abs(event.scrollingDeltaX) ? event.scrollingDeltaY : event.scrollingDeltaX
                    let physical = event.isDirectionInvertedFromDevice ? -d : d
                    guard abs(physical) > 0.1, Date().timeIntervalSince(lastWheelSwitch) > 0.3 else { return nil }
                    lastWheelSwitch = Date()
                    store.selectAdjacentSpread(physical < 0 ? 1 : -1)
                    return nil
                }
                // Not zoomed in: a sideways two-finger swipe on the trackpad goes to the next or previous spread.
                guard event.momentumPhase.isEmpty else { return nil }
                if event.phase.contains(.began) { swipeAccumulated = 0; swipeFired = false }
                swipeAccumulated += event.scrollingDeltaX
                if !swipeFired, abs(swipeAccumulated) > 90, abs(event.scrollingDeltaX) >= abs(event.scrollingDeltaY) {
                    swipeFired = true
                    store.selectAdjacentSpread(swipeAccumulated < 0 ? 1 : -1)
                }
                if event.phase.contains(.ended) || event.phase.contains(.cancelled) { swipeAccumulated = 0 }
                return nil
            }
            let factor: CGFloat = event.hasPreciseScrollingDeltas ? 1 : 10
            let o = store.canvasOffset, lim = panLimit
            store.canvasOffset = CGSize(
                width: min(max(o.width + event.scrollingDeltaX * factor, -lim.width), lim.width),
                height: min(max(o.height + event.scrollingDeltaY * factor, -lim.height), lim.height))
            return nil
        }
        // Three-finger swipe (when macOS is set to swipe between pages with three fingers).
        swipeMonitor = NSEvent.addLocalMonitorForEvents(matching: .swipe) { event in
            guard let window = event.window, window.attachedSheet == nil, event.deltaX != 0 else { return event }
            store.selectAdjacentSpread(event.deltaX > 0 ? -1 : 1)
            return nil
        }
        // V and H switch tools, like other design apps (not while typing in a field).
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard event.modifierFlags.intersection([.command, .control, .option]).isEmpty,
                  let window = event.window, window.attachedSheet == nil,
                  !(window.firstResponder is NSTextView) else { return event }
            switch event.charactersIgnoringModifiers?.lowercased() {
            case "v": store.tool = .select; return nil
            case "h": store.tool = .hand; return nil
            default: return event
            }
        }
        // Double-click anywhere on the editor zooms in on that point; again fits the spread.
        // Watched at the window level so clicks on photos count too (they still get selected).
        clickMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
            guard event.clickCount == 2, let window = event.window, window.attachedSheet == nil,
                  let content = window.contentView else { return event }
            let p = event.locationInWindow
            let point = CGPoint(x: p.x, y: content.bounds.height - p.y)
            guard editorFrame.contains(point), point.y > editorFrame.minY + 16, point.x > editorFrame.minX + 16,
                  point.y < editorFrame.maxY - 40 else { return event }
            store.toggleZoom(at: anchor(CGPoint(x: point.x - editorFrame.minX, y: point.y - editorFrame.minY)))
            return event
        }
    }

    /// With the hand tool, a transparent layer covers the editor: dragging moves a zoomed spread,
    /// or swipes to the next or previous spread when the spread fits the window.
    private func handLayer(spreadCount: Int, index: Int) -> some View {
        Color.white.opacity(0.001)
            .onHover { inside in
                if inside { (handDragging ? NSCursor.closedHand : NSCursor.openHand).push() } else { NSCursor.pop() }
            }
            .gesture(
                DragGesture(minimumDistance: 2)
                    .onChanged { v in
                        if !handDragging { handDragging = true; NSCursor.closedHand.set() }
                        if store.canvasZoom > 1.001 {
                            if handPanStart == nil { handPanStart = store.canvasOffset }
                            let start = handPanStart ?? .zero, lim = panLimit
                            store.canvasOffset = CGSize(
                                width: min(max(start.width + v.translation.width, -lim.width), lim.width),
                                height: min(max(start.height + v.translation.height, -lim.height), lim.height))
                        } else {
                            // Resist at the first and last spread.
                            let dx = v.translation.width
                            let atEnd = (dx > 0 && index == 0) || (dx < 0 && index == spreadCount - 1)
                            handSwipeDX = atEnd ? dx / 4 : dx
                        }
                    }
                    .onEnded { v in
                        handDragging = false
                        NSCursor.openHand.set()
                        handPanStart = nil
                        if store.canvasZoom <= 1.001 {
                            let dx = v.predictedEndTranslation.width
                            if dx < -120, index < spreadCount - 1 { store.selectAdjacentSpread(1) }
                            else if dx > 120, index > 0 { store.selectAdjacentSpread(-1) }
                        }
                        withAnimation(.easeOut(duration: 0.2)) { handSwipeDX = 0 }
                    })
    }

    private func removeScrollMonitor() {
        if let m = scrollMonitor { NSEvent.removeMonitor(m) }
        if let m = clickMonitor { NSEvent.removeMonitor(m) }
        if let m = swipeMonitor { NSEvent.removeMonitor(m) }
        if let m = keyMonitor { NSEvent.removeMonitor(m) }
        swipeMonitor = nil
        keyMonitor = nil
        scrollMonitor = nil
        clickMonitor = nil
    }

    var body: some View {
        ZStack {
            Color(nsColor: .underPageBackgroundColor)
                .contentShape(Rectangle())
                .onTapGesture { store.selectedPlacementID = nil; store.keyboardArea = .spread }
            if let spread = store.selectedSpread, let index = store.selectedSpreadIndex {
                GeometryReader { geo in
                    let settings = store.project.settings
                    let size = settings.spreadSize
                    let fit = max(min((geo.size.width - 40) * 0.74 / size.width, (geo.size.height - 76) / size.height), 1)
                    let zoom = store.canvasZoom
                    let scale = fit * zoom
                    let spreadW = size.width * scale, spreadH = size.height * scale
                    let mid = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2 + 8)
                    // Keep at least part of the zoomed spread on screen.
                    let maxDX = max(0, (spreadW - geo.size.width) / 2 + 60)
                    let maxDY = max(0, (spreadH - geo.size.height) / 2 + 60)
                    let off = CGSize(width: min(max(store.canvasOffset.width, -maxDX), maxDX),
                                     height: min(max(store.canvasOffset.height, -maxDY), maxDY))
                    let center = CGPoint(x: mid.x + off.width + handSwipeDX, y: mid.y + off.height)
                    let spreads = store.project.spreads

                    if zoom <= 1.001 {
                        // Neighbouring spreads peek in at the sides; click one to go to it.
                        ForEach([-1, 1], id: \.self) { offset in
                            let j = index + offset
                            if spreads.indices.contains(j) {
                                SpreadCanvas(spread: spreads[j], scale: scale, interactive: false)
                                    .opacity(0.35)
                                    .contentShape(Rectangle())
                                    .onTapGesture { store.selectSpread(spreads[j].id) }
                                    .help(offset < 0 ? "Previous spread" : "Next spread")
                                    .position(x: center.x + CGFloat(offset) * (spreadW + 36), y: center.y)
                            }
                        }
                        if index == spreads.count - 1 {
                            NewSpreadDropZone(afterIndex: index)
                                .frame(width: spreadW, height: spreadH)
                                .position(x: center.x + spreadW + 36, y: center.y)
                        }
                    }
                    SpreadCanvas(spread: spread, scale: scale, interactive: true)
                        .shadow(color: .black.opacity(0.25), radius: 8, y: 3)
                        .position(center)

                    if store.tool == .hand {
                        handLayer(spreadCount: spreads.count, index: index)
                    }

                    // Rulers stay at the edges of the editor and follow zoom and scrolling.
                    Ruler(origin: center.x - spreadW / 2, length: spreadW, pointsPerInch: scale,
                          settings: settings, vertical: false)
                        .frame(width: geo.size.width, height: 16)
                        .position(x: geo.size.width / 2, y: 8)
                    Ruler(origin: center.y - spreadH / 2, length: spreadH, pointsPerInch: scale,
                          settings: settings, vertical: true)
                        .frame(width: 16, height: geo.size.height - 16)
                        .position(x: 8, y: geo.size.height / 2 + 8)

                    ZoomControl()
                        .position(x: geo.size.width - 84, y: geo.size.height - 22)
                    BackgroundDropWell(spread: spread)
                        .position(x: 120, y: geo.size.height - 22)

                    Color.clear
                        .frame(width: 0, height: 0)
                        .onAppear { editorFrame = geo.frame(in: .global); panLimit = CGSize(width: maxDX, height: maxDY) }
                        .onChange(of: geo.frame(in: .global)) { _, f in editorFrame = f }
                        .onChange(of: CGSize(width: maxDX, height: maxDY)) { _, l in
                            panLimit = l
                            // Keep the stored pan inside the limits, so scrolling responds straight away.
                            let o = store.canvasOffset
                            let c = CGSize(width: min(max(o.width, -l.width), l.width), height: min(max(o.height, -l.height), l.height))
                            if c != o { store.canvasOffset = c }
                        }
                }
                .clipped()
                .contentShape(Rectangle())
                // Trackpad pinch.
                .simultaneousGesture(
                    MagnifyGesture()
                        .onChanged { value in
                            if pinchStart == nil { pinchStart = store.canvasZoom }
                            store.setZoom((pinchStart ?? 1) * value.magnification, anchor: anchor(value.startLocation))
                        }
                        .onEnded { _ in pinchStart = nil })
                .onAppear(perform: installScrollMonitor)
                .onDisappear(perform: removeScrollMonitor)
            } else {
                VStack(spacing: 14) {
                    Image(systemName: "book.pages")
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)
                    Text(store.project.photos.isEmpty
                         ? "Import your photos to start an album."
                         : "Use Auto Design to lay out your photos, or add an empty spread.")
                        .foregroundStyle(.secondary)
                    HStack {
                        if store.project.photos.isEmpty {
                            Button("New Album…") { store.showNewAlbum = true }
                            Button("Import Photos…") { store.importWithPanel() }
                                .buttonStyle(.borderedProminent)
                        } else {
                            Button("Auto Design") { store.autoDesign() }
                                .buttonStyle(.borderedProminent)
                            Button("New Album…") { store.showNewAlbum = true }
                            Button("Add Empty Spread") { store.addEmptySpread() }
                        }
                    }
                }
            }
        }
    }
}

/// Horizontal strip of layouts for the selected spread, shown above the editor.
struct LayoutStrip: View {
    @Environment(AlbumStore.self) private var store
    let spread: Spread
    let index: Int

    var body: some View {
        let layouts = store.layouts(for: spread)
        let current = store.layoutIndex(for: spread)
        let size = store.project.settings.spreadSize
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Text(layouts.isEmpty
                     ? "Spread \(index + 1): add photos to see layouts"
                     : "Spread \(index + 1): \(layouts.count) matching layouts"
                        + (spread.background != nil ? " with background" : ""))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if current == nil && !layouts.isEmpty {
                    Label("Custom (edited)", systemImage: "hand.draw").font(.caption)
                    Button("Reset") { store.resetCustomFrames(spread.id) }
                        .controlSize(.small)
                }
                Spacer()
                if !spread.placements.isEmpty {
                    Button("Save as Template") { store.saveAsTemplate(spread) }
                        .controlSize(.small)
                        .help("Save this arrangement to reuse on other spreads with \(spread.placements.count) photos")
                }
            }
            if !layouts.isEmpty {
                LayoutRow(title: "Match photo order", count: layouts.count, selected: current,
                          spreadSize: size, frames: { layouts[$0] },
                          choose: { store.chooseLayout(spread.id, index: $0) },
                          step: { store.shuffleLayout(spread.id, by: $0) })
                let mine = store.templates(forPhotoCount: spread.placements.count)
                if !mine.isEmpty {
                    let applied = mine.firstIndex { t in
                        spread.customFrames.map { LayoutEngine.sameFrames(t.frames(for: size), $0) } ?? false
                    }
                    LayoutRow(title: "My templates", count: mine.count, selected: applied,
                              spreadSize: size, frames: { mine[$0].frames(for: size) },
                              choose: { store.applyTemplate(spread.id, mine[$0]) },
                              step: nil,
                              remove: { store.deleteTemplate(mine[$0].id) })
                }
                let rearranged = store.rearrangedLayouts(for: spread)
                if !rearranged.isEmpty {
                    LayoutRow(title: "Rearrange photos", count: rearranged.count, selected: nil,
                              spreadSize: size, frames: { rearranged[$0].frames },
                              choose: { store.applyRearranged(spread.id, rearranged[$0]) },
                              step: nil)
                } else if spread.placements.count >= 3 && spread.background == nil {
                    HStack(spacing: 8) {
                        Text("Rearrange photos").font(.caption).foregroundStyle(.secondary)
                            .frame(width: 70, alignment: .leading)
                        Text("Photos can be rearranged only when the spread has both horizontal and vertical photos.")
                            .font(.caption).foregroundStyle(.tertiary)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

/// A ruler along the top or left of the spread, in the album's units.
private struct Ruler: View {
    /// Where 0 sits along the ruler, and the spread's length, in points.
    let origin: CGFloat
    let length: CGFloat
    let pointsPerInch: CGFloat
    let settings: AlbumSettings
    let vertical: Bool

    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(nsColor: .windowBackgroundColor).opacity(0.92)))
            let unit = settings.units
            let pointsPerUnit = pointsPerInch / CGFloat(unit.fromInches(1, dpi: settings.dpi))
            guard pointsPerUnit > 0 else { return }
            // Label spacing: the smallest "nice" step at least 50 points apart.
            let steps: [CGFloat] = [0.1, 0.2, 0.5, 1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000]
            let major = steps.first { $0 * pointsPerUnit >= 50 } ?? 5000
            let minor = major / 5
            let minorPts = minor * pointsPerUnit
            let extent = vertical ? size.height : size.width
            let first = max(0, Int((-origin / minorPts).rounded(.down)))
            let last = min(Int(length / minorPts), Int(((extent - origin) / minorPts).rounded(.up)))
            guard first <= last else { return }
            for i in first...last {
                let value = CGFloat(i) * minor
                let pos = origin + value * pointsPerUnit
                let isMajor = i % 5 == 0
                let tick: CGFloat = isMajor ? 8 : 4
                var path = Path()
                if vertical {
                    path.move(to: CGPoint(x: size.width, y: pos))
                    path.addLine(to: CGPoint(x: size.width - tick, y: pos))
                } else {
                    path.move(to: CGPoint(x: pos, y: size.height))
                    path.addLine(to: CGPoint(x: pos, y: size.height - tick))
                }
                ctx.stroke(path, with: .color(.secondary), lineWidth: 0.5)
                if isMajor {
                    let text = major < 1 ? String(format: "%.1f", value) : String(Int(value.rounded()))
                    let label = Text(text).font(.system(size: 8)).foregroundStyle(.secondary)
                    if vertical {
                        ctx.draw(label, at: CGPoint(x: 1, y: pos + 1), anchor: .topLeading)
                    } else {
                        ctx.draw(label, at: CGPoint(x: pos + 2, y: 0), anchor: .topLeading)
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// Drop a photo here to use it as the background of the whole spread.
private struct BackgroundDropWell: View {
    @Environment(AlbumStore.self) private var store
    let spread: Spread
    @State private var isTargeted = false

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "photo.on.rectangle")
            Text(spread.background == nil ? "Drop here for background" : "Drop to change background")
                .font(.caption)
            if let bg = spread.background {
                Button { store.removePlacement(spreadID: spread.id, placementID: bg.id) } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.borderless)
                .help("Remove the background photo")
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(isTargeted ? AnyShapeStyle(Color.accentColor.opacity(0.3)) : AnyShapeStyle(.regularMaterial), in: Capsule())
        .overlay(Capsule().strokeBorder(isTargeted ? Color.accentColor : .secondary.opacity(0.4),
                                        style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
        .dropDestination(for: String.self) { items, _ in
            guard let id = PhotoDrag.ids(from: items).first else { return false }
            store.setBackground(id, on: spread.id)
            return true
        } isTargeted: { isTargeted = $0 }
        .help("Drag a photo here to fill the whole spread with it; other photos sit on top")
    }
}

/// Zoom buttons and the current zoom level, at the bottom-right of the editor.
private struct ZoomControl: View {
    @Environment(AlbumStore.self) private var store

    var body: some View {
        HStack(spacing: 2) {
            Button { store.zoomOut() } label: { Image(systemName: "minus.magnifyingglass") }
                .help("Zoom out (⌘−)")
                .disabled(store.canvasZoom <= 1.001)
            Button { store.zoomToFit() } label: {
                Text(store.canvasZoom <= 1.001 ? "Fit" : "\(Int((store.canvasZoom * 100).rounded()))%")
                    .font(.caption.monospacedDigit())
                    .frame(width: 40)
            }
            .help("Fit the spread in the window (⌘0)")
            Button { store.zoomIn() } label: { Image(systemName: "plus.magnifyingglass") }
                .help("Zoom in (⌘=). You can also double-click or pinch.")
                .disabled(store.canvasZoom >= AlbumStore.maxZoom)
        }
        .buttonStyle(.borderless)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(.regularMaterial, in: Capsule())
    }
}

/// Placeholder after the last spread: drop photos here to start a new spread.
private struct NewSpreadDropZone: View {
    @Environment(AlbumStore.self) private var store
    let afterIndex: Int
    @State private var isTargeted = false

    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
            .foregroundStyle(isTargeted ? Color.accentColor : Color.secondary.opacity(0.6))
            .background(Color.secondary.opacity(isTargeted ? 0.15 : 0.08))
            .overlay(alignment: .leading) {
                VStack(spacing: 8) {
                    Image(systemName: "photo.badge.plus").font(.largeTitle)
                    Text("Drop photos here\nfor a new spread").multilineTextAlignment(.center)
                }
                .foregroundStyle(.secondary)
                .padding(.leading, 24)
            }
            .contentShape(Rectangle())
            .onTapGesture { store.addEmptySpread() }
            .dropDestination(for: String.self) { items, _ in
                let ids = PhotoDrag.ids(from: items)
                guard !ids.isEmpty else { return false }
                store.createSpread(with: ids, after: afterIndex)
                return true
            } isTargeted: { isTargeted = $0 }
    }
}

/// One row of layout thumbnails with a title and arrows.
private struct LayoutRow: View {
    let title: String
    let count: Int
    let selected: Int?
    let spreadSize: CGSize
    let frames: (Int) -> [CGRect]
    let choose: (Int) -> Void
    let step: ((Int) -> Void)?
    var remove: ((Int) -> Void)? = nil

    var body: some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 70, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            ScrollViewReader { proxy in
                HStack(spacing: 4) {
                    Button { if let step { step(-1) } else { withAnimation { proxy.scrollTo(0, anchor: .leading) } } } label: {
                        Image(systemName: "chevron.left")
                    }
                    .buttonStyle(.borderless)
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: 8) {
                            ForEach(0..<count, id: \.self) { i in
                                LayoutPreview(frames: frames(i), spreadSize: spreadSize)
                                    .frame(width: 54 * spreadSize.width / spreadSize.height, height: 54)
                                    .overlay {
                                        Rectangle().strokeBorder(
                                            i == selected ? Color.accentColor : Color.secondary.opacity(0.35),
                                            lineWidth: i == selected ? 2.5 : 1)
                                    }
                                    .contentShape(Rectangle())
                                    .onTapGesture { choose(i) }
                                    .contextMenu {
                                        if let remove {
                                            Button("Delete Template", role: .destructive) { remove(i) }
                                        }
                                    }
                                    .id(i)
                            }
                        }
                        .padding(.vertical, 2)
                        .background(HorizontalWheelScroll())
                    }
                    Button { if let step { step(1) } else { withAnimation { proxy.scrollTo(count - 1, anchor: .trailing) } } } label: {
                        Image(systemName: "chevron.right")
                    }
                    .buttonStyle(.borderless)
                }
                .onChange(of: selected) { _, i in
                    if let i { withAnimation { proxy.scrollTo(i, anchor: .center) } }
                }
            }
        }
        .frame(height: 60)
    }
}

/// Draws one spread. `scale` is points per inch.
struct SpreadCanvas: View {
    @Environment(AlbumStore.self) private var store
    let spread: Spread
    let scale: CGFloat
    let interactive: Bool

    @State private var resizeStart: [CGRect]?
    // Box selection on empty canvas (screen points in the spread's space).
    @State private var marqueeStart: CGPoint?
    @State private var marqueeRect: CGRect?
    @State private var marqueeBase: Set<UUID> = []

    /// Coordinate space of the spread, in screen points from its top-left corner.
    static let space = "SpreadCanvas"

    var body: some View {
        let s = store.project.settings
        let size = CGSize(width: s.spreadSize.width * scale, height: s.spreadSize.height * scale)
        let frames = store.frames(for: spread)
        let items = Array(zip(spread.placements, frames))
        let screenFrames = frames.map {
            CGRect(x: $0.minX * scale, y: $0.minY * scale, width: $0.width * scale, height: $0.height * scale)
        }
        let swap = interactive ? store.swapDrag.flatMap { $0.spreadID == spread.id ? $0 : nil } : nil

        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Color(cgColor: s.background.cgColor))
                .frame(width: size.width, height: size.height)
                .onTapGesture { store.selectedPlacementID = nil; store.keyboardArea = .spread }
                .gesture(marquee)
                .allowsHitTesting(interactive)

            if let bg = spread.background, let photo = store.photo(bg.photoID) {
                PlacementView(spreadID: spread.id, placement: bg, photo: photo,
                              size: size, interactive: interactive, index: -1, scale: scale)
                    .frame(width: size.width, height: size.height)
                    .allowsHitTesting(interactive)
            }

            ForEach(Array(items.enumerated()), id: \.element.0.id) { index, item in
                let (placement, frame) = item
                if let photo = store.photo(placement.photoID) {
                    let frameSize = CGSize(width: frame.width * scale, height: frame.height * scale)
                    PlacementView(spreadID: spread.id, placement: placement, photo: photo,
                                  size: frameSize, interactive: interactive, index: index, scale: scale,
                                  canvasFrames: screenFrames)
                        .frame(width: frameSize.width, height: frameSize.height)
                        .opacity(swap?.source == index ? 0.4 : 1)
                        .position(x: frame.midX * scale, y: frame.midY * scale)
                }
            }
            .allowsHitTesting(interactive)

            // Inside of the cover, next to a single first/last page
            if let side = store.forcedSide(spread) {
                ZStack {
                    Rectangle().fill(Color(white: 0.55))
                    if interactive {
                        Text("Inside cover").font(.callout).foregroundStyle(.white.opacity(0.85))
                    }
                }
                .frame(width: size.width / 2, height: size.height)
                .position(x: side == .right ? size.width / 4 : size.width * 3 / 4, y: size.height / 2)
                .allowsHitTesting(false)
            }

            // Safe zone guides
            if interactive {
                SafeZoneGuides(settings: s, scale: scale)
                    .allowsHitTesting(false)
            }

            // Alignment guides while moving or resizing a frame
            if interactive, let active = store.activeFrameIndex {
                let lines = FrameEditing.alignmentLines(frames, index: active, settings: s)
                Path { p in
                    for x in lines.xs {
                        p.move(to: CGPoint(x: x * scale, y: 0))
                        p.addLine(to: CGPoint(x: x * scale, y: size.height))
                    }
                    for y in lines.ys {
                        p.move(to: CGPoint(x: 0, y: y * scale))
                        p.addLine(to: CGPoint(x: size.width, y: y * scale))
                    }
                }
                .stroke(Color.blue.opacity(0.85), lineWidth: 1)
                .allowsHitTesting(false)
            }

            // Center fold
            Rectangle()
                .fill(Color.black.opacity(interactive ? 0.18 : 0.1))
                .frame(width: 1, height: size.height)
                .position(x: size.width / 2, y: size.height / 2)
                .allowsHitTesting(false)

            let group = interactive ? store.selectedFrameIndices(spread) : []
            if group.count > 1, let box = FrameEditing.bounds(frames, group) {
                // Several photos selected: one box around them, resized as a group.
                Rectangle()
                    .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                    .frame(width: box.width * scale, height: box.height * scale)
                    .position(x: box.midX * scale, y: box.midY * scale)
                    .allowsHitTesting(false)
                groupHandles(box: box, indices: group, settings: s)
            } else if interactive, let selected = store.selectedPlacementID,
               let index = spread.placements.firstIndex(where: { $0.id == selected }),
               frames.indices.contains(index) {
                resizeHandles(frame: frames[index], index: index, settings: s)
            }

            if let r = marqueeRect {
                Rectangle()
                    .fill(Color.accentColor.opacity(0.12))
                    .overlay(Rectangle().strokeBorder(Color.accentColor, lineWidth: 1))
                    .frame(width: r.width, height: r.height)
                    .position(x: r.midX, y: r.midY)
                    .allowsHitTesting(false)
            }

            // Drag-to-swap: highlight the target frame and float the dragged photo under the pointer
            if let swap {
                if let t = swap.target, screenFrames.indices.contains(t) {
                    let r = screenFrames[t]
                    Rectangle()
                        .fill(Color.accentColor.opacity(0.15))
                        .overlay(Rectangle().strokeBorder(Color.accentColor, lineWidth: 3))
                        .frame(width: r.width, height: r.height)
                        .position(x: r.midX, y: r.midY)
                        .allowsHitTesting(false)
                }
                if spread.placements.indices.contains(swap.source),
                   let photo = store.photo(spread.placements[swap.source].photoID) {
                    let longest: CGFloat = 120
                    let w = photo.aspect >= 1 ? longest : longest * photo.aspect
                    let h = photo.aspect >= 1 ? longest / photo.aspect : longest
                    ThumbnailView(url: photo.url, maxPixel: ThumbnailLoader.bucket(longest * 2), contentMode: .fit)
                        .frame(width: w, height: h)
                        .overlay(Rectangle().strokeBorder(Color.white, lineWidth: 2))
                        .shadow(radius: 6)
                        .opacity(0.9)
                        .position(swap.location)
                        .allowsHitTesting(false)
                }
            }

            if spread.placements.isEmpty && spread.background == nil && interactive {
                Text("Drag photos here")
                    .foregroundStyle(.secondary)
                    .frame(width: size.width, height: size.height)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipped()
        .coordinateSpace(.named(SpreadCanvas.space))
        .dropDestination(for: String.self) { items, _ in
            guard interactive else { return false }
            let ids = PhotoDrag.ids(from: items)
            guard !ids.isEmpty else { return false }
            store.addPhotos(ids, to: spread.id)
            return true
        }
    }
}

/// Dashed outlines of the area inside the safe zone on each page.
private struct SafeZoneGuides: View {
    let settings: AlbumSettings
    let scale: CGFloat

    var body: some View {
        let s = settings
        let pageW = s.pageWidth, h = s.pageHeight
        let rects = [
            CGRect(x: s.safeOuter, y: s.safeTopBottom,
                   width: pageW - s.safeOuter - s.insideMargin, height: h - 2 * s.safeTopBottom),
            CGRect(x: pageW + s.insideMargin, y: s.safeTopBottom,
                   width: pageW - s.safeOuter - s.insideMargin, height: h - 2 * s.safeTopBottom),
        ]
        Path { path in
            for r in rects where r.width > 0 && r.height > 0 {
                path.addRect(CGRect(x: r.minX * scale, y: r.minY * scale, width: r.width * scale, height: r.height * scale))
            }
        }
        .stroke(Color.accentColor.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
    }
}

extension SpreadCanvas {
    private static let handles: [(FrameEdges, UnitPoint)] = [
        ([.left, .top], .topLeading), (.top, .top), ([.right, .top], .topTrailing),
        (.left, .leading), (.right, .trailing),
        ([.left, .bottom], .bottomLeading), (.bottom, .bottom), ([.right, .bottom], .bottomTrailing),
    ]

    @ViewBuilder
    fileprivate func resizeHandles(frame: CGRect, index: Int, settings: AlbumSettings) -> some View {
        ForEach(Self.handles, id: \.0.rawValue) { edges, anchor in
            let x = (frame.minX + frame.width * anchor.x) * scale
            let y = (frame.minY + frame.height * anchor.y) * scale
            Rectangle()
                .fill(Color.white)
                .overlay(Rectangle().strokeBorder(Color.accentColor, lineWidth: 1.5))
                .frame(width: 10, height: 10)
                .contentShape(Rectangle().inset(by: -5))
                .onHover { inside in
                    if inside { Self.cursor(for: edges).push() } else { NSCursor.pop() }
                }
                .gesture(
                    DragGesture(minimumDistance: 1, coordinateSpace: .global)
                        .onChanged { value in
                            if resizeStart == nil {
                                resizeStart = store.beginFrameEdit(spread.id)
                                store.activeFrameIndex = index
                            }
                            guard let start = resizeStart else { return }
                            // Hold Shift to resize only this photo.
                            let linked = !NSEvent.modifierFlags.contains(.shift)
                            if let updated = FrameEditing.resize(start, index: index, edges: edges,
                                                                 dx: value.translation.width / scale,
                                                                 dy: value.translation.height / scale,
                                                                 settings: settings, linked: linked) {
                                store.setCustomFrames(spread.id, updated)
                            }
                        }
                        .onEnded { _ in
                            resizeStart = nil
                            store.activeFrameIndex = nil
                        }
                )
                // Position last so only the handle itself, not the whole spread, takes the drag.
                .position(x: x, y: y)
        }
    }

    /// Handles on the box around several selected photos. Dragging one resizes the whole group;
    /// hold ⇧ on a corner to keep its proportions.
    @ViewBuilder
    fileprivate func groupHandles(box: CGRect, indices: [Int], settings: AlbumSettings) -> some View {
        ForEach(Self.handles, id: \.0.rawValue) { edges, anchor in
            let x = (box.minX + box.width * anchor.x) * scale
            let y = (box.minY + box.height * anchor.y) * scale
            Rectangle()
                .fill(Color.accentColor)
                .overlay(Rectangle().strokeBorder(Color.white, lineWidth: 1.5))
                .frame(width: 11, height: 11)
                .contentShape(Rectangle().inset(by: -5))
                .onHover { inside in
                    if inside { Self.cursor(for: edges).push() } else { NSCursor.pop() }
                }
                .gesture(
                    DragGesture(minimumDistance: 1, coordinateSpace: .global)
                        .onChanged { value in
                            if resizeStart == nil { resizeStart = store.beginFrameEdit(spread.id) }
                            guard let start = resizeStart else { return }
                            let keepAspect = NSEvent.modifierFlags.contains(.shift)
                            if let updated = FrameEditing.resizeGroup(start, indices: indices, edges: edges,
                                                                      dx: value.translation.width / scale,
                                                                      dy: value.translation.height / scale,
                                                                      settings: settings, keepAspect: keepAspect) {
                                store.setCustomFrames(spread.id, updated)
                            }
                        }
                        .onEnded { _ in resizeStart = nil }
                )
                .position(x: x, y: y)
        }
    }

    /// Drag across empty canvas to select the photos the box touches (⌘ or ⇧ adds to the selection).
    fileprivate var marquee: some Gesture {
        DragGesture(minimumDistance: 3, coordinateSpace: .named(SpreadCanvas.space))
            .onChanged { value in
                guard interactive, scale > 0 else { return }
                if marqueeStart == nil {
                    marqueeStart = value.startLocation
                    let mods = NSApp.currentEvent?.modifierFlags ?? NSEvent.modifierFlags
                    marqueeBase = mods.contains(.command) || mods.contains(.shift) ? store.spreadSelection : []
                    if store.selectedSpreadID != spread.id { store.selectSpread(spread.id) }
                }
                guard let start = marqueeStart else { return }
                let r = CGRect(x: min(start.x, value.location.x), y: min(start.y, value.location.y),
                               width: abs(value.location.x - start.x), height: abs(value.location.y - start.y))
                marqueeRect = r
                let inches = CGRect(x: r.minX / scale, y: r.minY / scale, width: r.width / scale, height: r.height / scale)
                store.selectFrames(in: inches, on: spread, adding: marqueeBase)
            }
            .onEnded { _ in
                marqueeStart = nil
                marqueeRect = nil
            }
    }

    private static func cursor(for edges: FrameEdges) -> NSCursor {
        if edges == .left || edges == .right { return .resizeLeftRight }
        if edges == .top || edges == .bottom { return .resizeUpDown }
        return .crosshair
    }
}

struct PlacementView: View {
    @Environment(AlbumStore.self) private var store
    let spreadID: UUID
    let placement: Placement
    let photo: Photo
    let size: CGSize
    let interactive: Bool
    let index: Int
    let scale: CGFloat
    /// Every frame on the spread in canvas coordinates, used to find a drop target when swapping.
    var canvasFrames: [CGRect] = []

    private enum DragMode { case crop(CGPoint), move([CGRect]), moveGroup([CGRect], [Int]), swap(CGPoint) }
    @State private var dragMode: DragMode?
    @State private var isTargeted = false

    var body: some View {
        let ir = PlacementGeometry.imageRect(frame: size, imageAspect: photo.aspect,
                                             focusX: placement.focusX, focusY: placement.focusY, zoom: placement.zoom)
        let selected = interactive && store.spreadSelection.contains(placement.id)
        let k = PlacementGeometry.coverScale(frame: size, image: ir.size, angleDegrees: placement.angle)
        let pixels = max(ir.width, ir.height) * k * (interactive ? 2 : 1.5)
        // Border and corner radius are in points (1/72 inch); `scale` is screen points per inch.
        let pointsToScreen = scale / 72
        let radius = min(placement.cornerRadius * pointsToScreen, min(size.width, size.height) / 2)
        let shape = RoundedRectangle(cornerRadius: radius)

        ZStack(alignment: .topLeading) {
            ThumbnailView(url: photo.url, maxPixel: ThumbnailLoader.bucket(pixels), contentMode: .fit)
                .brightness(placement.brightnessAmount)
                .contrast(placement.contrastAmount)
                .saturation(placement.saturationAmount)
                .frame(width: ir.width, height: ir.height)
                .offset(x: ir.minX, y: ir.minY)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .scaleEffect(k)
        .rotationEffect(.degrees(placement.angle))
        .frame(width: size.width, height: size.height)
        .clipShape(shape)
        .overlay {
            if placement.borderWidth > 0 {
                shape.strokeBorder(Color(cgColor: placement.borderColor.cgColor),
                                   lineWidth: max(placement.borderWidth * pointsToScreen, 0.5))
            }
        }
        .opacity(placement.opacity)
        .contentShape(Rectangle())
        .overlay {
            if selected || isTargeted {
                Rectangle().strokeBorder(Color.accentColor, lineWidth: 3)
            }
        }
        .onTapGesture {
            store.clickPlacement(placement.id, isBackground: index < 0,
                                 modifiers: NSApp.currentEvent?.modifierFlags ?? NSEvent.modifierFlags)
        }
        .gesture(
            DragGesture(minimumDistance: 3, coordinateSpace: .named(SpreadCanvas.space))
                .onChanged { value in
                    if dragMode == nil {
                        store.selectedPlacementID = placement.id
                        // Option-drag moves the frame; a plain drag moves the photo inside it.
                        if index >= 0, NSEvent.modifierFlags.contains(.option), let frames = store.beginFrameEdit(spreadID) {
                            let group = store.selectedSpread.map { store.selectedFrameIndices($0) } ?? []
                            if group.count > 1, group.contains(index) {
                                dragMode = .moveGroup(frames, group)
                            } else {
                                dragMode = .move(frames)
                                store.activeFrameIndex = index
                            }
                        } else {
                            store.pushUndo()
                            dragMode = .crop(CGPoint(x: placement.focusX, y: placement.focusY))
                        }
                    }
                    // Dragging a photo out of its frame switches from cropping to swapping.
                    if case .crop(let start) = dragMode, index >= 0, canvasFrames.indices.contains(index),
                       !canvasFrames[index].contains(value.location) {
                        store.updatePlacement(spreadID: spreadID, placementID: placement.id, undoable: false) {
                            $0.focusX = start.x
                            $0.focusY = start.y
                        }
                        dragMode = .swap(start)
                    }
                    switch dragMode {
                    case .swap:
                        let target = canvasFrames.indices.last { $0 != index && canvasFrames[$0].contains(value.location) }
                        store.swapDrag = SwapDrag(spreadID: spreadID, source: index, target: target, location: value.location)
                    case .crop(let start):
                        let overX = ir.width - size.width, overY = ir.height - size.height
                        var fx = start.x, fy = start.y
                        if overX > 0.5 { fx = min(max(start.x - value.translation.width / overX, 0), 1) }
                        if overY > 0.5 { fy = min(max(start.y - value.translation.height / overY, 0), 1) }
                        store.updatePlacement(spreadID: spreadID, placementID: placement.id, undoable: false) {
                            $0.focusX = fx
                            $0.focusY = fy
                        }
                    case .move(let frames):
                        let moved = FrameEditing.move(frames, index: index,
                                                      dx: value.translation.width / scale,
                                                      dy: value.translation.height / scale,
                                                      settings: store.project.settings)
                        store.setCustomFrames(spreadID, moved)
                    case .moveGroup(let frames, let group):
                        let moved = FrameEditing.moveGroup(frames, indices: group,
                                                           dx: value.translation.width / scale,
                                                           dy: value.translation.height / scale,
                                                           settings: store.project.settings)
                        store.setCustomFrames(spreadID, moved)
                    case nil:
                        break
                    }
                }
                .onEnded { _ in
                    if case .swap = dragMode, let swap = store.swapDrag, let target = swap.target {
                        // Undo was recorded when the drag started.
                        store.swapPlacements(spreadID: spreadID, swap.source, target, undoable: false)
                        store.selectedPlacementID = placement.id
                    }
                    store.swapDrag = nil
                    dragMode = nil
                    store.activeFrameIndex = nil
                }
        )
        .dropDestination(for: String.self) { items, _ in
            let ids = PhotoDrag.ids(from: items)
            guard let id = ids.first else { return false }
            if index < 0 || ids.count > 1 {
                // Dropping on the background, or dropping several photos, adds them in new frames.
                store.addPhotos(ids, to: spreadID)
            } else {
                store.replacePhoto(spreadID: spreadID, placementID: placement.id, with: id)
            }
            return true
        } isTargeted: { isTargeted = index >= 0 && $0 }
        .contextMenu {
            if index < 0 {
                Button("Reset Crop") {
                    store.updatePlacement(spreadID: spreadID, placementID: placement.id) {
                        $0.focusX = 0.5; $0.focusY = 0.5; $0.zoom = 1
                    }
                }
                Button("Remove Background", role: .destructive) {
                    store.removePlacement(spreadID: spreadID, placementID: placement.id)
                }
            } else {
                framedMenu
            }
        }
    }

    @ViewBuilder private var framedMenu: some View {
            Button("Use as Spread Background") { store.setBackground(placement.photoID, on: spreadID) }
            Divider()
            Button("Swap with Previous") { store.swapPlacement(spreadID: spreadID, placementID: placement.id, by: -1) }
            Button("Swap with Next") { store.swapPlacement(spreadID: spreadID, placementID: placement.id, by: 1) }
            Divider()
            Button("Move to Previous Spread") {
                store.movePlacement(spreadID: spreadID, placementID: placement.id, toSpreadOffset: -1)
            }
            Button("Move to Next Spread") {
                store.movePlacement(spreadID: spreadID, placementID: placement.id, toSpreadOffset: 1)
            }
            Divider()
            Button("Reset Crop") {
                store.updatePlacement(spreadID: spreadID, placementID: placement.id) {
                    $0.focusX = 0.5; $0.focusY = 0.5; $0.zoom = 1
                }
            }
            Button("Remove from Spread", role: .destructive) {
                store.removePlacement(spreadID: spreadID, placementID: placement.id)
            }
    }
}

struct SpreadStripView: View {
    @Environment(AlbumStore.self) private var store

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                LazyHStack(spacing: 14) {
                    ForEach(Array(store.project.spreads.enumerated()), id: \.element.id) { index, spread in
                        SpreadThumbCell(index: index, spread: spread)
                            .id(spread.id)
                    }
                    StripAddButton()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(HorizontalWheelScroll())
            }
            .background(Color(nsColor: .windowBackgroundColor))
            .onChange(of: store.selectedSpreadID) { _, id in
                if let id { withAnimation { proxy.scrollTo(id, anchor: .center) } }
            }
        }
    }
}

private struct SpreadThumbCell: View {
    @Environment(AlbumStore.self) private var store
    let index: Int
    let spread: Spread
    @State private var isTargeted = false

    var body: some View {
        let selected = store.selectedSpreadID == spread.id
        let scale = 80 / store.project.settings.spreadSize.height
        VStack(spacing: 4) {
            SpreadCanvas(spread: spread, scale: scale, interactive: false)
                .allowsHitTesting(false)
                .overlay {
                    Rectangle().strokeBorder(
                        selected || isTargeted ? Color.accentColor : Color.secondary.opacity(0.3),
                        lineWidth: selected || isTargeted ? 3 : 1)
                }
            Text("\(index + 1)")
                .font(.caption)
                .foregroundStyle(selected ? .primary : .secondary)
        }
        .contentShape(Rectangle())
        .onTapGesture { store.selectSpread(spread.id) }
        .dropDestination(for: String.self) { items, _ in
            let ids = PhotoDrag.ids(from: items)
            guard !ids.isEmpty else { return false }
            store.addPhotos(ids, to: spread.id)
            return true
        } isTargeted: { isTargeted = $0 }
        .contextMenu {
            Button("Move Left") { store.moveSpread(spread.id, by: -1) }
            Button("Move Right") { store.moveSpread(spread.id, by: 1) }
            Divider()
            Button("Delete Spread", role: .destructive) { store.deleteSpread(spread.id) }
        }
    }
}

/// The + at the end of the spread strip: click for an empty spread, or drop photos on it for a new spread.
private struct StripAddButton: View {
    @Environment(AlbumStore.self) private var store
    @State private var isTargeted = false

    var body: some View {
        Button { store.addEmptySpread() } label: {
            Image(systemName: "plus")
                .font(.title2)
                .frame(width: 56, height: 80)
        }
        .buttonStyle(.bordered)
        .overlay {
            if isTargeted {
                RoundedRectangle(cornerRadius: 6).strokeBorder(Color.accentColor, lineWidth: 3)
            }
        }
        .help("Add an empty spread, or drop photos here for a new spread")
        .dropDestination(for: String.self) { items, _ in
            let ids = PhotoDrag.ids(from: items)
            guard !ids.isEmpty else { return false }
            store.createSpread(with: ids, after: store.project.spreads.count - 1)
            return true
        } isTargeted: { isTargeted = $0 }
    }
}
