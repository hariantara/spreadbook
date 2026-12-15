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
                    layoutGallery(spread)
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
        return GroupBox {
            VStack(alignment: .leading, spacing: 6) {
                LabeledContent("Page", value: "\(fmt(s.pageWidth)) × \(fmt(s.pageHeight)) in")
                LabeledContent("Spreads", value: "\(store.project.spreads.count)")
                LabeledContent("Photos placed", value: "\(store.project.photos.count - store.unusedPhotoCount) / \(store.project.photos.count)")
                Button("Album Settings…") { store.showSettings = true }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
            }
            .font(.callout)
        } label: {
            Text("Album").font(.headline)
        }
    }

    private func spreadSection(_ spread: Spread, index: Int) -> some View {
        let pageMode = Binding<PageMode>(
            get: { spread.pageMode },
            set: { store.setPageMode(spread.id, $0) })
        return GroupBox {
            VStack(alignment: .leading, spacing: 8) {
                Picker("Pages", selection: pageMode) {
                    ForEach(PageMode.allCases) { Text($0.title).tag($0) }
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

    @ViewBuilder
    private func layoutGallery(_ spread: Spread) -> some View {
        let layouts = store.layouts(for: spread)
        let current = store.layoutIndex(for: spread)
        let size = store.project.settings.spreadSize
        GroupBox {
            VStack(alignment: .leading, spacing: 8) {
                if layouts.isEmpty {
                    Text("Add photos to this spread to see layouts.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    if current == nil {
                        HStack {
                            Label("Custom (edited)", systemImage: "hand.draw")
                                .font(.caption)
                            Spacer()
                            Button("Reset") { store.resetCustomFrames(spread.id) }
                                .controlSize(.small)
                        }
                    }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                        ForEach(layouts.indices, id: \.self) { i in
                            LayoutPreview(frames: layouts[i], spreadSize: size)
                                .aspectRatio(size.width / size.height, contentMode: .fit)
                                .overlay {
                                    Rectangle().strokeBorder(
                                        i == current ? Color.accentColor : Color.secondary.opacity(0.35),
                                        lineWidth: i == current ? 2.5 : 1)
                                }
                                .contentShape(Rectangle())
                                .onTapGesture { store.chooseLayout(spread.id, index: i) }
                                .help("Layout \(i + 1)")
                        }
                    }
                }
            }
        } label: {
            HStack {
                Text("Layouts").font(.headline)
                Spacer()
                if layouts.count > 1 {
                    Button { store.shuffleLayout(spread.id, by: -1) } label: { Image(systemName: "chevron.left") }
                        .buttonStyle(.borderless)
                    Button { store.shuffleLayout(spread.id, by: 1) } label: { Image(systemName: "chevron.right") }
                        .buttonStyle(.borderless)
                }
            }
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
