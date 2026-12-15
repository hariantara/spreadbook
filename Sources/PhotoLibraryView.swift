import SwiftUI

struct PhotoLibraryView: View {
    @Environment(AlbumStore.self) private var store
    @State private var showUnusedOnly = false
    @State private var renaming: PhotoBin?
    @State private var newName = ""
    @State private var removing: PhotoBin?

    var body: some View {
        let bin = store.selectedBinID.flatMap { id in store.project.bins.first { $0.id == id } }
        let inBin = bin.map { b in store.project.photos.filter { $0.binID == b.id } } ?? store.project.photos
        let photos = showUnusedOnly ? inBin.filter { (store.usageCount[$0.id] ?? 0) == 0 } : inBin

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

            Picker("Show", selection: $showUnusedOnly) {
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
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 6)], spacing: 6) {
                        ForEach(photos) { photo in
                            LibraryCell(photo: photo, useCount: store.usageCount[photo.id] ?? 0)
                        }
                    }
                    .padding(8)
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

private struct LibraryCell: View {
    @Environment(AlbumStore.self) private var store
    let photo: Photo
    let useCount: Int

    var body: some View {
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
            .contentShape(Rectangle())
            .help(photo.fileName)
            .draggable(photo.id.uuidString) {
                ThumbnailView(url: photo.url, maxPixel: 256)
                    .frame(width: 80, height: 80)
                    .clipped()
            }
            .onTapGesture(count: 2) { store.addPhotoToCurrentSpread(photo.id) }
            .contextMenu {
                Button("Add to Current Spread") { store.addPhotoToCurrentSpread(photo.id) }
                Button("Use as Background of Current Spread") {
                    if let id = store.selectedSpreadID { store.setBackground(photo.id, on: id) }
                }
                .disabled(store.selectedSpreadID == nil)
                Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([photo.url]) }
                Divider()
                Button("Remove from Album", role: .destructive) { store.removePhotoFromLibrary(photo.id) }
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
