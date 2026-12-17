import SwiftUI

struct PhotoLibraryView: View {
    @Environment(AlbumStore.self) private var store
    @State private var renaming: PhotoBin?
    @State private var newName = ""
    @State private var removing: PhotoBin?
    // Box selection: drag across empty space in the library.
    @State private var cellFrames: [UUID: CGRect] = [:]
    @State private var marqueeStart: CGPoint?
    @State private var marqueeRect: CGRect?
    @State private var marqueeBase: Set<UUID> = []
    static let space = "PhotoLibrary"

    var body: some View {
        @Bindable var store = store
        let photos = store.visibleLibraryPhotos

        VStack(spacing: 0) {
            HStack {
                Text("Photos").font(.headline)
                Spacer()
                if !store.project.photos.isEmpty {
                    Text("\(store.unusedPhotoCount) of \(store.project.photos.count) unused")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 6)

            Picker("Show", selection: $store.libraryShowsUnusedOnly) {
                Text("All").tag(false)
                Text("Unused").tag(true)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 12)
            .padding(.bottom, 8)

            if !store.project.bins.isEmpty {
                binBar
            }

            Divider()

            if store.project.photos.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 36))
                        .foregroundStyle(.secondary)
                    Text("Drop photos or folders here")
                        .foregroundStyle(.secondary)
                    Button("Import Photos…") { store.importWithPanel() }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                GeometryReader { geo in
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 6)], spacing: 6) {
                            ForEach(photos) { photo in
                                LibraryCell(photo: photo, useCount: store.usageCount[photo.id] ?? 0,
                                            selected: store.librarySelection.contains(photo.id))
                                    .background(GeometryReader { g in
                                        Color.clear.preference(key: CellFramesKey.self,
                                                               value: [photo.id: g.frame(in: .named(Self.space))])
                                    })
                            }
                        }
                        .padding(8)
                        .frame(maxWidth: .infinity, minHeight: geo.size.height, alignment: .top)
                        .background {
                            // Empty space: click to clear the selection, drag to select with a box.
                            Color.clear
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    store.keyboardArea = .library
                                    store.clearLibrarySelection()
                                }
                                .gesture(marquee)
                        }
                        .overlay(alignment: .topLeading) {
                            if let r = marqueeRect {
                                Rectangle()
                                    .fill(Color.accentColor.opacity(0.15))
                                    .overlay(Rectangle().strokeBorder(Color.accentColor, lineWidth: 1))
                                    .frame(width: r.width, height: r.height)
                                    .offset(x: r.minX, y: r.minY)
                                    .allowsHitTesting(false)
                            }
                        }
                        .coordinateSpace(.named(Self.space))
                        .onPreferenceChange(CellFramesKey.self) { cellFrames = $0 }
                    }
                }
            }
        }
        .background(Color(nsColor: .controlBackgroundColor))
        .dropDestination(for: URL.self) { urls, _ in
            store.importPhotos(from: urls)
            return true
        }
        .alert("Rename Bin", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Name", text: $newName)
            Button("Rename") { if let b = renaming { store.renameBin(b.id, to: newName) }; renaming = nil }
            Button("Cancel", role: .cancel) { renaming = nil }
        }
        .confirmationDialog(removing.map { "Remove “\($0.name)” from the album?" } ?? "",
                            isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })) {
            Button("Remove Bin and Its Photos", role: .destructive) {
                if let b = removing { store.removeBin(b.id) }
                removing = nil
            }
        } message: {
            Text("Its photos are taken out of the album and its spreads. The files on disk are not touched. You can undo this with ⌘Z.")
        }
    }

    private var marquee: some Gesture {
        DragGesture(minimumDistance: 3, coordinateSpace: .named(Self.space))
            .onChanged { value in
                if marqueeStart == nil {
                    marqueeStart = value.startLocation
                    let mods = NSApp.currentEvent?.modifierFlags ?? NSEvent.modifierFlags
                    // ⌘ or ⇧ adds to the current selection; a plain drag starts a new one.
                    marqueeBase = mods.contains(.command) || mods.contains(.shift) ? store.librarySelection : []
                    store.keyboardArea = .library
                }
                guard let start = marqueeStart else { return }
                let rect = CGRect(x: min(start.x, value.location.x), y: min(start.y, value.location.y),
                                  width: abs(value.location.x - start.x), height: abs(value.location.y - start.y))
                marqueeRect = rect
                let visible = Set(store.visibleLibraryPhotos.map(\.id))
                let hits = cellFrames.filter { visible.contains($0.key) && $0.value.intersects(rect) }.keys
                store.librarySelection = marqueeBase.union(hits)
            }
            .onEnded { _ in
                marqueeStart = nil
                marqueeRect = nil
            }
    }

    /// One chip per imported folder, plus All. The folder just added is selected after an import.
    private var binBar: some View {
        let counts = Dictionary(grouping: store.project.photos, by: \.binID).mapValues(\.count)
        return VStack(alignment: .leading, spacing: 4) {
            Text("Bins").font(.caption).foregroundStyle(.secondary)
                .padding(.horizontal, 12)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    BinChip(title: "All", count: store.project.photos.count, selected: store.selectedBinID == nil) {
                        store.selectedBinID = nil
                    }
                    ForEach(store.project.bins) { b in
                        BinChip(title: b.name, count: counts[b.id] ?? 0, selected: store.selectedBinID == b.id) {
                            store.selectedBinID = b.id
                        }
                        .help(b.path)
                        .contextMenu {
                            Button("Rename…") { newName = b.name; renaming = b }
                            Button("Show in Finder") {
                                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: b.path)])
                            }
                            Divider()
                            Button("Remove Bin…", role: .destructive) { removing = b }
                        }
                    }
                }
                .padding(.horizontal, 12)
                .background(HorizontalWheelScroll())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 8)
    }
}

private struct BinChip: View {
    let title: String
    let count: Int
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: title == "All" ? "photo.stack" : "folder")
                Text(title).lineLimit(1)
                Text("\(count)").foregroundStyle(selected ? .white.opacity(0.8) : .secondary)
            }
            .font(.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(selected ? Color.accentColor : Color.secondary.opacity(0.15), in: Capsule())
            .foregroundStyle(selected ? .white : .primary)
        }
        .buttonStyle(.plain)
    }
}

private struct CellFramesKey: PreferenceKey {
    static let defaultValue: [UUID: CGRect] = [:]
    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue()) { $1 }
    }
}

private struct LibraryCell: View {
    @Environment(AlbumStore.self) private var store
    let photo: Photo
    let useCount: Int
    let selected: Bool

    var body: some View {
        let acted = store.libraryPhotosActedOn(photo.id)
        ThumbnailView(url: photo.url, maxPixel: 256)
            .frame(minWidth: 0, maxWidth: .infinity)
            .aspectRatio(1, contentMode: .fit)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .opacity(useCount > 0 ? 0.55 : 1)
            .overlay(alignment: .topTrailing) {
                if useCount > 0 {
                    Image(systemName: "checkmark.circle.fill")
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, Color.accentColor)
                        .padding(4)
                }
            }
            .overlay {
                if selected {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.accentColor.opacity(0.2))
                        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color.accentColor, lineWidth: 3))
                }
            }
            .contentShape(Rectangle())
            .help(photo.fileName)
            .draggable(PhotoDrag.payload(acted)) {
                ThumbnailView(url: photo.url, maxPixel: 256)
                    .frame(width: 80, height: 80)
                    .clipped()
                    .overlay(alignment: .topTrailing) {
                        if acted.count > 1 {
                            Text("\(acted.count)")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.accentColor, in: Capsule())
                                .padding(4)
                        }
                    }
            }
            .gesture(TapGesture(count: 2).onEnded { store.doubleClickLibraryPhoto(photo.id) })
            .simultaneousGesture(TapGesture().onEnded {
                store.clickLibraryPhoto(photo.id, modifiers: NSApp.currentEvent?.modifierFlags ?? NSEvent.modifierFlags)
            })
            .contextMenu {
                Button(acted.count > 1 ? "Add \(acted.count) Photos to Current Spread" : "Add to Current Spread") {
                    store.addPhotosToCurrentSpread(acted)
                }
                Button("Use as Background of Current Spread") {
                    if let id = store.selectedSpreadID { store.setBackground(photo.id, on: id) }
                }
                .disabled(store.selectedSpreadID == nil)
                Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([photo.url]) }
                Divider()
                Button(acted.count > 1 ? "Remove \(acted.count) Photos from Album" : "Remove from Album",
                       role: .destructive) { store.removePhotosFromLibrary(Set(acted)) }
            }
    }
}

struct ThumbnailView: View {
    let url: URL
    let maxPixel: Int
    var contentMode: ContentMode = .fill

    @State private var image: NSImage?
    @State private var failed = false

    var body: some View {
        ZStack {
            if let image = image ?? ThumbnailLoader.shared.cached(url: url, maxPixel: maxPixel) {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: contentMode)
            } else if failed {
                Color.gray.opacity(0.25)
                Image(systemName: "exclamationmark.triangle")
                    .foregroundStyle(.secondary)
            } else {
                Color.gray.opacity(0.15)
            }
        }
        .task(id: "\(url.path)#\(maxPixel)") {
            let loaded = await ThumbnailLoader.shared.image(url: url, maxPixel: maxPixel)
            image = loaded
            failed = loaded == nil
        }
    }
}
