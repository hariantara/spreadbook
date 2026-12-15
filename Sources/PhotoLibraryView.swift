import SwiftUI

struct PhotoLibraryView: View {
    @Environment(AlbumStore.self) private var store
    @State private var showUnusedOnly = false

    var body: some View {
        let photos = showUnusedOnly
            ? store.project.photos.filter { (store.usageCount[$0.id] ?? 0) == 0 }
            : store.project.photos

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
