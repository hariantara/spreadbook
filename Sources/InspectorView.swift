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
                    } else {
                        tips
                    }
                }
            }
            .padding(12)
        }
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
        let layoutCount = store.layouts(for: spread).count
        let current = layoutCount > 0 ? ((spread.variant % layoutCount) + layoutCount) % layoutCount + 1 : 0
        return GroupBox {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Button { store.shuffleLayout(spread.id, by: -1) } label: { Image(systemName: "chevron.left") }
                    Spacer()
                    Text(layoutCount > 0 ? "Layout \(current) of \(layoutCount)" : "No photos")
                        .font(.callout)
                    Spacer()
                    Button { store.shuffleLayout(spread.id, by: 1) } label: { Image(systemName: "chevron.right") }
                }
                .disabled(layoutCount < 2)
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
                Text("• Drag photos from the left onto a frame to replace it, or onto empty space to add.")
                Text("• ⌘L tries the next layout. ⌘← / ⌘→ switch spreads.")
                Text("• Delete removes the selected photo.")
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
