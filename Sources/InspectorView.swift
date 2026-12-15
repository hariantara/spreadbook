import SwiftUI

struct InspectorView: View {
    @Environment(AlbumStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                albumSection
                if let spread = store.selectedSpread, let index = store.selectedSpreadIndex {
                    spreadSection(spread, index: index)
                    if let placement = store.selectedPlacement, let photo = store.photo(placement.photoID) {
                        photoSection(spread: spread, placement: placement, photo: photo)
                    }
                    spreadGrid
                    tips
                }
            }
            .padding(12)
        }
        .defaultScrollAnchor(.top)
        .background(Color(nsColor: .controlBackgroundColor))
    }

    private var albumSection: some View {
        let s = store.project.settings
        let u = s.units, dpi = s.dpi
        let photos = store.project.photos
        let horizontal = photos.filter { $0.aspect > 1.05 }.count
        let vertical = photos.filter { $0.aspect < 0.95 }.count
        let square = photos.count - horizontal - vertical
        let placed = photos.count - store.unusedPhotoCount
        func len(_ v: Double) -> String { u.format(v, dpi: dpi) }

        return VStack(alignment: .leading, spacing: 14) {
            GroupBox {
                VStack(alignment: .leading, spacing: 10) {
                    InfoGroup(rows: [
                        ("Full spread layouts", s.avoidGutter ? "No" : "Yes"),
                        ("Spread width", len(s.outputWidth)),
                        ("Spread height", len(s.outputHeight)),
                    ])
                    InfoGroup(rows: [
                        ("Trim left/right", len(s.trimOuter)),
                        ("Trim top/bottom", len(s.trimTopBottom)),
                        ("Trim inside", len(s.trimInside)),
                    ])
                    InfoGroup(rows: [
                        ("Safe zone left/right", len(s.safeOuter)),
                        ("Safe zone top/bottom", len(s.safeTopBottom)),
                        ("Safe zone inside", len(s.safeInside)),
                    ])
                    InfoGroup(rows: [
                        ("First spread", s.startsWith == .fullSpread ? "Double page" : "Single page"),
                        ("Last spread", s.endsWith == .fullSpread ? "Double page" : "Single page"),
                    ])
                    Divider()
                    VStack(alignment: .leading, spacing: 3) {
                        Text("**\(store.project.spreads.count)** spreads · **\(placed)** of \(photos.count) photos placed")
                        Text("**\(photos.count)** photos: \(horizontal) horizontal, \(vertical) vertical, \(square) square")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    Button("Edit Album Settings…") { store.showSettings = true }
                        .frame(maxWidth: .infinity)
                }
            } label: {
                HStack {
                    Text("Album Info").font(.headline)
                    Spacer()
                    Text("\(len(s.pageWidth)) × \(len(s.pageHeight))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                    Picker("Color profile", selection: Binding(
                        get: { s.colorProfile },
                        set: { v in var n = s; n.colorProfile = v; store.applySettings(n) })) {
                        ForEach(ColorProfile.allCases) { Text($0.title).tag($0) }
                    }
                    Picker("Units", selection: Binding(
                        get: { s.units },
                        set: { v in var n = s; n.units = v; store.applySettings(n) })) {
                        ForEach(LengthUnit.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                .font(.callout)
            } label: {
                Text("Album Preferences").font(.headline)
            }
        }
    }

    private func spreadSection(_ spread: Spread, index: Int) -> some View {
        let pageMode = Binding<PageMode>(
            get: { spread.pageMode },
            set: { store.setPageMode(spread.id, $0) })
        return GroupBox {
            VStack(alignment: .leading, spacing: 8) {
                if let side = store.forcedSide(spread) {
                    Label(side == .right ? "First page of the album (right page only)" : "Last page of the album (left page only)",
                          systemImage: "book.closed")
                        .font(.caption)
                    Text("Change this in Album Settings → Layout type.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    Picker("Pages", selection: pageMode) {
                        ForEach(PageMode.allCases) { Text($0.title).tag($0) }
                    }
                }
                Text("\(spread.placements.count) of \(Spread.maxPhotos) photos")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                HStack {
                    Button("Move Left") { store.moveSpread(spread.id, by: -1) }
                        .disabled(index == 0)
                    Button("Move Right") { store.moveSpread(spread.id, by: 1) }
                        .disabled(index == store.project.spreads.count - 1)
                }
                .frame(maxWidth: .infinity)
                Button("Delete Spread", role: .destructive) { store.deleteSpread(spread.id) }
                    .frame(maxWidth: .infinity)
            }
        } label: {
            Text("Spread \(index + 1) of \(store.project.spreads.count)").font(.headline)
        }
    }

    private var spreadGrid: some View {
        let size = store.project.settings.spreadSize
        let pages = store.project.spreads.enumerated().reduce(0) { total, item in
            total + (store.forcedSide(item.element) == nil ? 2 : 1)
        }
        return GroupBox {
            VStack(alignment: .leading, spacing: 8) {
                Text("\(store.project.spreads.count) spreads (\(pages) pages)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(Array(store.project.spreads.enumerated()), id: \.element.id) { i, spread in
                        GeometryReader { geo in
                            SpreadCanvas(spread: spread, scale: geo.size.width / size.width, interactive: false)
                        }
                        .aspectRatio(size.width / size.height, contentMode: .fit)
                        .overlay {
                            Rectangle().strokeBorder(
                                spread.id == store.selectedSpreadID ? Color.accentColor : Color.secondary.opacity(0.3),
                                lineWidth: spread.id == store.selectedSpreadID ? 2.5 : 1)
                        }
                        .overlay(alignment: .bottomLeading) {
                            Text("\(i + 1)")
                                .font(.caption2.bold())
                                .padding(.horizontal, 4)
                                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 3))
                                .padding(3)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { store.selectSpread(spread.id) }
                    }
                }
            }
        } label: {
            Text("Spread Grid").font(.headline)
        }
    }

    private func photoSection(spread: Spread, placement: Placement, photo: Photo) -> some View {
        let frames = store.frames(for: spread)
        let idx = spread.placements.firstIndex { $0.id == placement.id }
        let frame = idx.flatMap { frames.indices.contains($0) ? frames[$0] : nil }
        let effectiveDPI: Int? = frame.map { f in
            let ir = PlacementGeometry.imageRect(frame: f.size, imageAspect: photo.aspect,
                                                 focusX: 0.5, focusY: 0.5, zoom: placement.zoom)
            return Int(Double(photo.pixelWidth) / Double(ir.width))
        }
        let zoom = Binding<Double>(
            get: { placement.zoom },
            set: { value in
                store.updatePlacement(spreadID: spread.id, placementID: placement.id, undoable: false) { $0.zoom = value }
            })

        return GroupBox {
            VStack(alignment: .leading, spacing: 8) {
                Text(photo.fileName).font(.callout).lineLimit(1).truncationMode(.middle)
                Text("\(photo.pixelWidth) × \(photo.pixelHeight) px").font(.caption).foregroundStyle(.secondary)
                if let dpi = effectiveDPI {
                    Label("\(dpi) DPI when printed",
                          systemImage: dpi < 200 ? "exclamationmark.triangle.fill" : "checkmark.circle")
                        .font(.caption)
                        .foregroundStyle(dpi < 200 ? .orange : .secondary)
                        .help(dpi < 200 ? "This photo may look soft in print. Make its frame smaller or zoom out." : "Good print resolution.")
                }
                if let i = idx, let f = frame {
                    Divider()
                    let s = store.project.settings
                    Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 6) {
                        GridRow {
                            frameField("X", f.minX, s) { var r = f; r.origin.x = $0; store.setFrame(spread.id, index: i, to: r) }
                            frameField("Y", f.minY, s) { var r = f; r.origin.y = $0; store.setFrame(spread.id, index: i, to: r) }
                        }
                        GridRow {
                            frameField("W", f.width, s) { var r = f; r.size.width = $0; store.setFrame(spread.id, index: i, to: r) }
                            frameField("H", f.height, s) { var r = f; r.size.height = $0; store.setFrame(spread.id, index: i, to: r) }
                        }
                    }
                }
                Divider()
                Text("Zoom").font(.caption).foregroundStyle(.secondary)
                Slider(value: zoom, in: 1...3) { editing in
                    if editing { store.pushUndo() }
                }
                Button("Reset Crop") {
                    store.updatePlacement(spreadID: spread.id, placementID: placement.id) {
                        $0.focusX = 0.5; $0.focusY = 0.5; $0.zoom = 1
                    }
                }
                Divider()
                HStack {
                    Button { store.swapPlacement(spreadID: spread.id, placementID: placement.id, by: -1) } label: {
                        Label("Swap", systemImage: "arrow.left")
                    }
                    Button { store.swapPlacement(spreadID: spread.id, placementID: placement.id, by: 1) } label: {
                        Label("Swap", systemImage: "arrow.right")
                    }
                }
                HStack {
                    Button("◀ Spread") {
                        store.movePlacement(spreadID: spread.id, placementID: placement.id, toSpreadOffset: -1)
                    }
                    .help("Move this photo to the previous spread")
                    Button("Spread ▶") {
                        store.movePlacement(spreadID: spread.id, placementID: placement.id, toSpreadOffset: 1)
                    }
                    .help("Move this photo to the next spread")
                }
                Button("Remove from Spread", role: .destructive) {
                    store.removePlacement(spreadID: spread.id, placementID: placement.id)
                }
                .keyboardShortcut(.delete, modifiers: [])
            }
        } label: {
            Text("Photo").font(.headline)
        }
    }

    private func frameField(_ label: String, _ inches: CGFloat, _ s: AlbumSettings,
                            set: @escaping (CGFloat) -> Void) -> some View {
        HStack(spacing: 4) {
            Text(label).font(.caption.bold()).foregroundStyle(.secondary).frame(width: 12)
            LengthField(label: label, inches: Binding(get: { Double(inches) }, set: { set(CGFloat($0)) }),
                        unit: s.units, dpi: s.dpi)
                .labelsHidden()
                .font(.caption)
        }
    }

    private var tips: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Tips").font(.headline)
            Group {
                Text("• Click a photo to select it. Drag inside it to choose the crop.")
                Text("• Drag the square handles to resize. Photos next to it adjust too; hold ⇧ to resize only this one.")
                Text("• ⌥-drag a photo to move its frame.")
                Text("• Drag photos from the left onto a frame to replace it, or onto empty space to add.")
                Text("• ⌘L tries the next layout. ⌘← / ⌘→ switch spreads. Delete removes the selected photo.")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 4)
    }
}

func fmt(_ v: Double) -> String {
    v.formatted(.number.precision(.fractionLength(0...2)))
}

/// A small wireframe of a layout, used in the layout gallery.
struct LayoutPreview: View {
    let frames: [CGRect]
    let spreadSize: CGSize

    var body: some View {
        Canvas { ctx, size in
            let scale = size.width / spreadSize.width
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white))
            for f in frames {
                let r = CGRect(x: f.minX * scale, y: f.minY * scale, width: f.width * scale, height: f.height * scale)
                ctx.fill(Path(r), with: .color(Color(white: 0.62)))
            }
            var fold = Path()
            fold.move(to: CGPoint(x: size.width / 2, y: 0))
            fold.addLine(to: CGPoint(x: size.width / 2, y: size.height))
            ctx.stroke(fold, with: .color(.black.opacity(0.25)), lineWidth: 0.5)
        }
    }
}

/// A small block of label/value rows, as in the Album Info panel.
private struct InfoGroup: View {
    let rows: [(String, String)]

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 3) {
            ForEach(rows, id: \.0) { label, value in
                GridRow {
                    Text(label).foregroundStyle(.secondary)
                    Text(value).fontWeight(.medium)
                }
            }
        }
        .font(.caption)
    }
}
