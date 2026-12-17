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
            CollapsibleBox(id: "albumInfo") {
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

            CollapsibleBox(id: "albumPreferences") {
                VStack(alignment: .leading, spacing: 8) {
                    Picker("Color profile", selection: Binding(
                        get: { s.colorProfile },
                        set: { v in var n = s; n.colorProfile = v; store.applySettings(n) })) {
                        ForEach(ColorProfile.allCases) { Text($0.title).tag($0) }
                    }
                    Toggle("Fill the whole spread", isOn: Binding(
                        get: { s.fillSpread },
                        set: { v in var n = s; n.fillSpread = v; store.applySettings(n) }))
                        .help("Photos cover the spread edge to edge: no margins, no gaps, cropped to fill")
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
        return CollapsibleBox(id: "spread") {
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
                let picked = store.selectedFrameIndices(spread).count
                if picked > 1 {
                    Text("\(picked) photos selected. Drag the handles on the box around them to resize them together (⇧ on a corner keeps proportions); ⌥-drag one to move them all; Delete removes them.")
                        .font(.caption)
                        .foregroundStyle(Color.accentColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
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
        return CollapsibleBox(id: "spreadGrid") {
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
        let isBackground = spread.background?.id == placement.id
        let idx = spread.placements.firstIndex { $0.id == placement.id }
        let frame = isBackground ? CGRect(origin: .zero, size: store.project.settings.spreadSize)
            : idx.flatMap { frames.indices.contains($0) ? frames[$0] : nil }
        let effectiveDPI: Int? = frame.map { f in
            let ir = PlacementGeometry.imageRect(frame: f.size, imageAspect: photo.aspect,
                                                 focusX: 0.5, focusY: 0.5, zoom: placement.zoom)
            return Int(Double(photo.pixelWidth) / Double(ir.width))
        }

        return CollapsibleBox(id: "photo") {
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
                if isBackground {
                    Label("Spread background", systemImage: "photo.on.rectangle").font(.caption)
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
                if let f = frame {
                    CropPreview(spreadID: spread.id, placement: placement, photo: photo, frameSize: f.size)
                }
                Text("Design").font(.caption.bold()).foregroundStyle(.secondary)
                Grid(alignment: .leading, horizontalSpacing: 6, verticalSpacing: 4) {
                    designSlider("Scale", spread, placement, \.zoom, 1...3) { "\(Int(($0 * 100).rounded()))%" }
                    designSlider("Angle", spread, placement, \.angle, -45...45) { "\(Int($0.rounded()))°" }
                    designSlider("Opacity", spread, placement, \.opacity, 0...1) { "\(Int(($0 * 100).rounded()))%" }
                    designSlider("Border", spread, placement, \.borderWidth, 0...20) { "\(Int($0.rounded())) pt" }
                    designSlider("Radius", spread, placement, \.cornerRadius, 0...60) { "\(Int($0.rounded())) pt" }
                }
                if placement.borderWidth > 0 {
                    ColorPicker("Border color", selection: Binding(
                        get: { Color(cgColor: placement.borderColor.cgColor) },
                        set: { color in
                            guard let c = NSColor(color).usingColorSpace(.sRGB) else { return }
                            store.updatePlacement(spreadID: spread.id, placementID: placement.id) {
                                $0.borderColor = RGBColor(r: c.redComponent, g: c.greenComponent, b: c.blueComponent)
                            }
                        }), supportsOpacity: false)
                        .font(.caption)
                }
                Text("Tone").font(.caption.bold()).foregroundStyle(.secondary)
                Grid(alignment: .leading, horizontalSpacing: 6, verticalSpacing: 4) {
                    designSlider("Brightness", spread, placement, \.brightness, -100...100) { "\(Int($0.rounded()))" }
                    designSlider("Contrast", spread, placement, \.contrast, -100...100) { "\(Int($0.rounded()))" }
                    designSlider("Saturation", spread, placement, \.saturation, -100...100) { "\(Int($0.rounded()))" }
                }
                HStack {
                    Button("Black & White") {
                        store.updatePlacement(spreadID: spread.id, placementID: placement.id) {
                            $0.saturation = $0.saturation == -100 ? 0 : -100
                        }
                    }
                    Button("Reset All") {
                        store.updatePlacement(spreadID: spread.id, placementID: placement.id) { $0 = $0.resetDesign() }
                    }
                }
                .controlSize(.small)
                Divider()
                if !isBackground {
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
                Button("Use as Spread Background") { store.setBackground(placement.photoID, on: spread.id) }
                }
                Button(isBackground ? "Remove Background" : "Remove from Spread", role: .destructive) {
                    store.removePlacement(spreadID: spread.id, placementID: placement.id)
                }
                .help("Remove this photo from the spread (Delete)")
            }
        } label: {
            Text("Photo").font(.headline)
        }
    }

    private func designSlider(_ label: String, _ spread: Spread, _ placement: Placement,
                              _ key: WritableKeyPath<Placement, Double>, _ range: ClosedRange<Double>,
                              format: @escaping (Double) -> String) -> some View {
        GridRow {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Slider(value: Binding(
                get: { placement[keyPath: key] },
                set: { v in
                    store.updatePlacement(spreadID: spread.id, placementID: placement.id, undoable: false) {
                        $0[keyPath: key] = v
                    }
                }), in: range) { editing in
                if editing { store.pushUndo() }
            }
            .controlSize(.small)
            Text(format(placement[keyPath: key]))
                .font(.caption.monospacedDigit())
                .frame(width: 38, alignment: .trailing)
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
        CollapsibleBox(id: "tips") {
            VStack(alignment: .leading, spacing: 6) {
                Text("• Click a photo to select it. Drag inside it to choose the crop.")
                Text("• Drag the square handles to resize. Photos next to it adjust too; hold ⇧ to resize only this one.")
                Text("• ⌥-drag a photo to move its frame.")
                Text("• ⌘-click photos on the spread, press ⌘A, or drag a box on empty space to select several; drag the box handles to resize them together.")
                Text("• Drag a photo onto another one on the spread to swap them.")
                Text("• Drag photos from the left onto a frame to replace it, or onto empty space to add.")
                Text("• In the library, ⌘-click, ⇧-click, ⌘A or drag a box to select several photos, then drag them onto a spread. Delete removes them from the album.")
                Text("• ⌘L tries the next layout. ⌘← / ⌘→ switch spreads. Delete removes the selected photo.")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        } label: {
            Text("Tips").font(.headline)
        }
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

/// The whole photo with a box showing the part visible in the frame. Drag the box to change the crop.
private struct CropPreview: View {
    @Environment(AlbumStore.self) private var store
    let spreadID: UUID
    let placement: Placement
    let photo: Photo
    let frameSize: CGSize
    @State private var dragStart: CGPoint?

    var body: some View {
        let ir = PlacementGeometry.imageRect(frame: frameSize, imageAspect: photo.aspect,
                                             focusX: placement.focusX, focusY: placement.focusY, zoom: placement.zoom)
        // Visible part of the photo, as fractions of its width and height.
        let visW = min(frameSize.width / ir.width, 1), visH = min(frameSize.height / ir.height, 1)
        let visX = (1 - visW) * placement.focusX, visY = (1 - visH) * placement.focusY
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack(alignment: .topLeading) {
                ThumbnailView(url: photo.url, maxPixel: 512, contentMode: .fit)
                    .frame(width: w, height: h)
                    .opacity(0.45)
                ThumbnailView(url: photo.url, maxPixel: 512, contentMode: .fit)
                    .frame(width: w, height: h)
                    .mask(alignment: .topLeading) {
                        Rectangle().frame(width: visW * w, height: visH * h).offset(x: visX * w, y: visY * h)
                    }
                Rectangle()
                    .strokeBorder(Color.accentColor, lineWidth: 2)
                    .frame(width: visW * w, height: visH * h)
                    .offset(x: visX * w, y: visY * h)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { v in
                        if dragStart == nil {
                            dragStart = CGPoint(x: placement.focusX, y: placement.focusY)
                            store.pushUndo()
                        }
                        guard let start = dragStart else { return }
                        var fx = start.x, fy = start.y
                        if visW < 0.999 { fx = min(max(start.x + v.translation.width / w / (1 - visW), 0), 1) }
                        if visH < 0.999 { fy = min(max(start.y + v.translation.height / h / (1 - visH), 0), 1) }
                        store.updatePlacement(spreadID: spreadID, placementID: placement.id, undoable: false) {
                            $0.focusX = fx
                            $0.focusY = fy
                        }
                    }
                    .onEnded { _ in dragStart = nil }
            )
        }
        .aspectRatio(photo.aspect, contentMode: .fit)
        .frame(maxWidth: .infinity, maxHeight: 200)
        .help("Drag the box to choose which part of the photo shows")
    }
}

/// A panel section with a header that opens and closes it. Remembered between launches.
struct CollapsibleBox<Content: View, Label: View>: View {
    let content: Content
    let label: Label
    @AppStorage private var expanded: Bool

    init(id: String, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {
        self.content = content()
        self.label = label()
        _expanded = AppStorage(wrappedValue: true, "inspector.expanded.\(id)")
    }

    var body: some View {
        GroupBox {
            if expanded {
                content
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(.opacity)
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .rotationEffect(.degrees(expanded ? 90 : 0))
                label
            }
            .contentShape(Rectangle())
            .onTapGesture { withAnimation(.easeInOut(duration: 0.15)) { expanded.toggle() } }
            .help(expanded ? "Click to minimize" : "Click to expand")
        }
    }
}
