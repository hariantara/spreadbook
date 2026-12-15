import SwiftUI

struct SpreadEditorView: View {
    @Environment(AlbumStore.self) private var store

    var body: some View {
        ZStack {
            Color(nsColor: .underPageBackgroundColor)
                .contentShape(Rectangle())
                .onTapGesture { store.selectedPlacementID = nil }
            if let spread = store.selectedSpread {
                GeometryReader { geo in
                    let size = store.project.settings.spreadSize
                    let scale = min((geo.size.width - 64) / size.width, (geo.size.height - 64) / size.height)
                    SpreadCanvas(spread: spread, scale: max(scale, 1), interactive: true)
                        .shadow(color: .black.opacity(0.25), radius: 8, y: 3)
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                }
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
                            Button("Import Photos…") { store.importWithPanel() }
                                .buttonStyle(.borderedProminent)
                        } else {
                            Button("Auto Design") { store.autoDesign() }
                                .buttonStyle(.borderedProminent)
                            Button("Add Empty Spread") { store.addEmptySpread() }
                        }
                    }
                }
            }
        }
    }
}

/// Draws one spread. `scale` is points per inch.
struct SpreadCanvas: View {
    @Environment(AlbumStore.self) private var store
    let spread: Spread
    let scale: CGFloat
    let interactive: Bool

    @State private var resizeStart: [CGRect]?

    var body: some View {
        let s = store.project.settings
        let size = CGSize(width: s.spreadSize.width * scale, height: s.spreadSize.height * scale)
        let frames = store.frames(for: spread)
        let items = Array(zip(spread.placements, frames))

        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Color(cgColor: s.background.cgColor))
                .frame(width: size.width, height: size.height)
                .onTapGesture { store.selectedPlacementID = nil }
                .allowsHitTesting(interactive)

            ForEach(Array(items.enumerated()), id: \.element.0.id) { index, item in
                let (placement, frame) = item
                if let photo = store.photo(placement.photoID) {
                    let frameSize = CGSize(width: frame.width * scale, height: frame.height * scale)
                    PlacementView(spreadID: spread.id, placement: placement, photo: photo,
                                  size: frameSize, interactive: interactive, index: index, scale: scale)
                        .frame(width: frameSize.width, height: frameSize.height)
                        .position(x: frame.midX * scale, y: frame.midY * scale)
                }
            }
            .allowsHitTesting(interactive)

            // Center fold
            Rectangle()
                .fill(Color.black.opacity(interactive ? 0.18 : 0.1))
                .frame(width: 1, height: size.height)
                .position(x: size.width / 2, y: size.height / 2)
                .allowsHitTesting(false)

            if interactive, let selected = store.selectedPlacementID,
               let index = spread.placements.firstIndex(where: { $0.id == selected }),
               frames.indices.contains(index) {
                resizeHandles(frame: frames[index], index: index, settings: s)
            }

            if spread.placements.isEmpty && interactive {
                Text("Drag photos here")
                    .foregroundStyle(.secondary)
                    .frame(width: size.width, height: size.height)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipped()
        .dropDestination(for: String.self) { items, _ in
            guard interactive else { return false }
            let ids = items.compactMap(UUID.init(uuidString:))
            guard !ids.isEmpty else { return false }
            store.addPhotos(ids, to: spread.id)
            return true
        }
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
                .position(x: x, y: y)
                .onHover { inside in
                    if inside { Self.cursor(for: edges).push() } else { NSCursor.pop() }
                }
                .gesture(
                    DragGesture(minimumDistance: 1, coordinateSpace: .global)
                        .onChanged { value in
                            if resizeStart == nil { resizeStart = store.beginFrameEdit(spread.id) }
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
                        .onEnded { _ in resizeStart = nil }
                )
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

    private enum DragMode { case crop(CGPoint), move([CGRect]) }
    @State private var dragMode: DragMode?
    @State private var isTargeted = false

    var body: some View {
        let ir = PlacementGeometry.imageRect(frame: size, imageAspect: photo.aspect,
                                             focusX: placement.focusX, focusY: placement.focusY, zoom: placement.zoom)
        let selected = interactive && store.selectedPlacementID == placement.id
        let pixels = max(ir.width, ir.height) * (interactive ? 2 : 1.5)

        ZStack(alignment: .topLeading) {
            ThumbnailView(url: photo.url, maxPixel: ThumbnailLoader.bucket(pixels), contentMode: .fit)
                .frame(width: ir.width, height: ir.height)
                .offset(x: ir.minX, y: ir.minY)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipped()
        .contentShape(Rectangle())
        .overlay {
            if selected || isTargeted {
                Rectangle().strokeBorder(Color.accentColor, lineWidth: 3)
            }
        }
        .onTapGesture { store.selectedPlacementID = placement.id }
        .gesture(
            DragGesture(minimumDistance: 3, coordinateSpace: .global)
                .onChanged { value in
                    if dragMode == nil {
                        store.selectedPlacementID = placement.id
                        // Option-drag moves the frame; a plain drag moves the photo inside it.
                        if NSEvent.modifierFlags.contains(.option), let frames = store.beginFrameEdit(spreadID) {
                            dragMode = .move(frames)
                        } else {
                            store.pushUndo()
                            dragMode = .crop(CGPoint(x: placement.focusX, y: placement.focusY))
                        }
                    }
                    switch dragMode {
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
                    case nil:
                        break
                    }
                }
                .onEnded { _ in dragMode = nil }
        )
        .dropDestination(for: String.self) { items, _ in
            guard let id = items.first.flatMap(UUID.init(uuidString:)) else { return false }
            store.replacePhoto(spreadID: spreadID, placementID: placement.id, with: id)
            return true
        } isTargeted: { isTargeted = $0 }
        .contextMenu {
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
                    Button { store.addEmptySpread() } label: {
                        Image(systemName: "plus")
                            .font(.title2)
                            .frame(width: 56, height: 80)
                    }
                    .buttonStyle(.bordered)
                    .help("Add an empty spread")
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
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
            let ids = items.compactMap(UUID.init(uuidString:))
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
