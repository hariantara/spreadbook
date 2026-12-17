import SwiftUI
import AppKit
import UniformTypeIdentifiers

@MainActor
@Observable
final class AlbumStore {
    static weak var current: AlbumStore?
    static let fileType = UTType(filenameExtension: "spreadbook") ?? .json

    var project = AlbumProject() { didSet { projectChanged() } }
    var selectedSpreadID: UUID? {
        didSet { if oldValue != selectedSpreadID { canvasOffset = .zero } }
    }
    /// Canvas zoom: 1 fits the spread in the window. Offset pans the zoomed spread (points).
    var canvasZoom: CGFloat = 1
    var canvasOffset: CGSize = .zero
    static let maxZoom: CGFloat = 6
    /// Pointer tool in the editor: select and edit photos, or the hand to move around.
    var tool: EditorTool = .select
    /// The main selected photo on the spread (the one the Photo panel shows).
    var selectedPlacementID: UUID? {
        didSet {
            if let id = selectedPlacementID {
                keyboardArea = .spread
                if !spreadSelection.contains(id) { spreadSelection = [id] }
            } else if !spreadSelection.isEmpty {
                spreadSelection = []
            }
        }
    }
    /// Every selected photo on the current spread (several with ⌘-click, ⌘A or a box); includes the main one.
    var spreadSelection: Set<UUID> = []
    /// Photos selected in the library (for dragging several at once, Delete and ⌘A).
    var librarySelection: Set<UUID> = []
    /// Where the last click was, so Delete knows whether it means library photos or the spread photo.
    var keyboardArea: KeyboardArea = .spread
    /// Library filter: only photos not yet placed on any spread.
    var libraryShowsUnusedOnly = false
    @ObservationIgnored private var libraryAnchor: UUID?
    @ObservationIgnored private var keyMonitor: Any?
    var currentFileURL: URL?
    var isDirty = false
    var isImporting = false
    var exportProgress: Double?
    var statusMessage: String?
    var alertMessage: String?
    var showSettings = false
    var showNewAlbum = false
    var showExport = false
    /// The bin shown in the photo library; nil shows all photos.
    var selectedBinID: UUID?
    /// The frame being moved or resized right now (for alignment guides).
    var activeFrameIndex: Int?
    /// A photo being dragged onto another frame to swap places with it.
    var swapDrag: SwapDrag?

    private(set) var usageCount: [UUID: Int] = [:]
    private(set) var userTemplates: [UserTemplate] = TemplateLibrary.load()
    private(set) var canUndo = false
    private(set) var canRedo = false

    @ObservationIgnored private var photoIndex: [UUID: Photo] = [:]
    @ObservationIgnored private var layoutCache: [String: [[CGRect]]] = [:]
    @ObservationIgnored private var rearrangedCache: [String: [RearrangedLayout]] = [:]
    @ObservationIgnored private var undoStack: [AlbumProject] = []
    @ObservationIgnored private var redoStack: [AlbumProject] = []
    @ObservationIgnored private var autosaveTask: Task<Void, Never>?
    @ObservationIgnored private var statusTask: Task<Void, Never>?

    private struct AutosaveState: Codable {
        var project: AlbumProject
        var filePath: String?
        var dirty: Bool
    }

    init() {
        AlbumStore.current = self
        installKeyMonitor()
        #if DEBUG
        // Test hook: SPREADBOOK_TEST_IMPORT="/a:/b" imports each folder in turn, like dropping them one by one.
        if let list = ProcessInfo.processInfo.environment["SPREADBOOK_TEST_IMPORT"] {
            let folders = list.split(separator: ":").map { URL(fileURLWithPath: String($0), isDirectory: true) }
            Task { @MainActor in
                for f in folders {
                    try? await Task.sleep(for: .seconds(1))
                    importPhotos(from: [f])
                }
            }
        }
        // Test hook: SPREADBOOK_TEST_OPEN="/x.spreadbook" opens that album a few seconds after launch, as File ▸ Open does.
        if let path = ProcessInfo.processInfo.environment["SPREADBOOK_TEST_OPEN"] {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(4))
                openAfterConfirming(URL(fileURLWithPath: path))
            }
        }
        #endif
        if let data = try? Data(contentsOf: Self.autosaveURL),
           let state = try? JSONDecoder().decode(AutosaveState.self, from: data) {
            project = state.project
            if let path = state.filePath, FileManager.default.fileExists(atPath: path) {
                currentFileURL = URL(fileURLWithPath: path)
            }
            projectChanged()
            isDirty = state.dirty
        }
    }

    // MARK: - Derived data

    var windowTitle: String {
        let name = currentFileURL?.deletingPathExtension().lastPathComponent ?? "Untitled Album"
        return isDirty ? "\(name) — Edited" : name
    }

    func photo(_ id: UUID) -> Photo? { photoIndex[id] }

    var selectedSpreadIndex: Int? {
        guard let id = selectedSpreadID else { return nil }
        return project.spreads.firstIndex { $0.id == id }
    }

    var selectedSpread: Spread? { selectedSpreadIndex.map { project.spreads[$0] } }

    var selectedPlacement: Placement? {
        guard let id = selectedPlacementID, let spread = selectedSpread else { return nil }
        if let bg = spread.background, bg.id == id { return bg }
        return spread.placements.first { $0.id == id }
    }

    var unusedPhotoCount: Int { project.photos.filter { (usageCount[$0.id] ?? 0) == 0 }.count }

    func layouts(for spread: Spread) -> [[CGRect]] {
        let s = project.settings
        let aspects = spread.placements.map { photoIndex[$0.photoID]?.aspect ?? 1.5 }
        let mode = effectivePageMode(spread)
        let hasBackground = spread.background != nil
        let key = "\(aspects)|\(mode.rawValue)|\(hasBackground)|\(s.layoutKey)"
        if let cached = layoutCache[key] { return cached }
        let result = hasBackground
            ? LayoutEngine.backgroundLayouts(aspects: aspects, settings: s)
            : LayoutEngine.layouts(aspects: aspects, settings: s, mode: mode)
        layoutCache[key] = result
        return result
    }

    /// Layouts that reorder the spread's photos for a better fit ("Rearrange" row).
    func rearrangedLayouts(for spread: Spread) -> [RearrangedLayout] {
        let aspects = spread.placements.map { photoIndex[$0.photoID]?.aspect ?? 1.5 }
        guard aspects.count >= 3, spread.background == nil else { return [] }
        let mode = effectivePageMode(spread)
        let key = "\(aspects)|\(mode.rawValue)|\(project.settings.layoutKey)"
        if let cached = rearrangedCache[key] { return cached }
        let result = LayoutEngine.rearrangedLayouts(aspects: aspects, settings: project.settings, mode: mode)
        if rearrangedCache.count > 200 { rearrangedCache.removeAll() }
        rearrangedCache[key] = result
        return result
    }

    /// Reorders the spread's photos and applies the matching layout.
    func applyRearranged(_ spreadID: UUID, _ layout: RearrangedLayout) {
        guard let i = project.spreads.firstIndex(where: { $0.id == spreadID }),
              layout.order.count == project.spreads[i].placements.count else { return }
        var reordered = project.spreads[i]
        reordered.placements = layout.order.map { project.spreads[i].placements[$0] }
        reordered.customFrames = nil
        let candidates = layouts(for: reordered)
        if let v = candidates.firstIndex(where: { LayoutEngine.sameFrames($0, layout.frames) }) {
            reordered.variant = v
        } else {
            reordered.customFrames = layout.frames
        }
        mutate { $0.spreads[i] = reordered }
    }

    // MARK: - Canvas zoom

    /// Sets the zoom, keeping the point `anchor` (measured from the editor's center) still.
    func setZoom(_ zoom: CGFloat, anchor: CGSize = .zero) {
        let z = min(max(zoom, 1), Self.maxZoom)
        let f = z / canvasZoom
        canvasOffset = CGSize(width: anchor.width - (anchor.width - canvasOffset.width) * f,
                              height: anchor.height - (anchor.height - canvasOffset.height) * f)
        canvasZoom = z
        if z <= 1.001 { canvasOffset = .zero }
    }

    func zoomIn() { setZoom(canvasZoom * 1.5) }
    func zoomOut() { setZoom(canvasZoom / 1.5) }
    func zoomToFit() { setZoom(1) }

    /// Double-click: zoom in on the clicked point, or back to fit when already zoomed.
    func toggleZoom(at anchor: CGSize) {
        if canvasZoom > 1.01 { zoomToFit() } else { setZoom(2.5, anchor: anchor) }
    }

    // MARK: - Templates and exact frame editing

    func templates(forPhotoCount n: Int) -> [UserTemplate] {
        userTemplates.filter { $0.photoCount == n }
    }

    func saveAsTemplate(_ spread: Spread) {
        let size = project.settings.spreadSize
        let frames = frames(for: spread)
        guard !frames.isEmpty else { return }
        let normalized = frames.map {
            CGRect(x: $0.minX / size.width, y: $0.minY / size.height,
                   width: $0.width / size.width, height: $0.height / size.height)
        }
        if userTemplates.contains(where: { LayoutEngine.sameFrames($0.frames, normalized) }) {
            showStatus("This layout is already saved as a template.")
            return
        }
        userTemplates.append(UserTemplate(frames: normalized))
        TemplateLibrary.save(userTemplates)
        showStatus("Saved as a template for \(frames.count) photo\(frames.count == 1 ? "" : "s").")
    }

    func deleteTemplate(_ id: UUID) {
        userTemplates.removeAll { $0.id == id }
        TemplateLibrary.save(userTemplates)
    }

    func applyTemplate(_ spreadID: UUID, _ template: UserTemplate) {
        guard let i = project.spreads.firstIndex(where: { $0.id == spreadID }),
              template.photoCount == project.spreads[i].placements.count else { return }
        let frames = template.frames(for: project.settings.spreadSize)
        mutate { $0.spreads[i].customFrames = frames }
    }

    /// Sets one frame's position and size exactly (inches). Ignored if it would leave the spread
    /// or be smaller than the minimum size.
    func setFrame(_ spreadID: UUID, index: Int, to rect: CGRect) {
        guard let frames = project.spreads.first(where: { $0.id == spreadID }).map({ frames(for: $0) }),
              frames.indices.contains(index) else { return }
        let size = project.settings.spreadSize
        guard rect.width >= FrameEditing.minSize, rect.height >= FrameEditing.minSize,
              rect.minX >= -0.001, rect.minY >= -0.001,
              rect.maxX <= size.width + 0.001, rect.maxY <= size.height + 0.001 else {
            showStatus("That position would put the photo outside the spread.")
            return
        }
        guard var updated = beginFrameEdit(spreadID) else { return }
        updated[index] = rect
        setCustomFrames(spreadID, updated)
    }

    /// Uses a photo as the spread's background (replacing any earlier one). If the photo was
    /// already in a frame on this spread, it moves to the background.
    func setBackground(_ photoID: UUID, on spreadID: UUID) {
        guard photoIndex[photoID] != nil,
              let i = project.spreads.firstIndex(where: { $0.id == spreadID }) else { return }
        let bg = Placement(photoID: photoID)
        mutate { p in
            p.spreads[i].placements.removeAll { $0.photoID == photoID }
            p.spreads[i].background = bg
            p.spreads[i].variant = 0
            p.spreads[i].customFrames = nil
        }
        selectedPlacementID = bg.id
    }

    /// Creates a new spread after the given one, holding the dropped photos.
    func createSpread(with photoIDs: [UUID], after index: Int) {
        let valid = photoIDs.filter { photoIndex[$0] != nil }
        if valid.count > Spread.maxPhotos {
            showStatus("A spread can hold up to \(Spread.maxPhotos) photos. The first \(Spread.maxPhotos) were added.")
        }
        let ids = Array(valid.prefix(Spread.maxPhotos))
        let spread = Spread(placements: ids.map { Placement(photoID: $0) })
        let at = min(index + 1, project.spreads.count)
        mutate { $0.spreads.insert(spread, at: at) }
        selectSpread(spread.id)
    }

    /// The page a spread is limited to because the album starts or ends with a single page, if any.
    func forcedSide(_ spread: Spread) -> PageMode? {
        let s = project.settings
        guard let i = project.spreads.firstIndex(where: { $0.id == spread.id }) else { return nil }
        if i == 0 && s.startsWith == .singlePage { return .right }
        if i == project.spreads.count - 1 && i > 0 && s.endsWith == .singlePage { return .left }
        return nil
    }

    func effectivePageMode(_ spread: Spread) -> PageMode {
        forcedSide(spread) ?? spread.pageMode
    }

    /// Index of the generated layout in use, or nil when the frames were edited by hand.
    func layoutIndex(for spread: Spread) -> Int? {
        if hasCustomFrames(spread) { return nil }
        let count = layouts(for: spread).count
        guard count > 0 else { return nil }
        return ((spread.variant % count) + count) % count
    }

    func hasCustomFrames(_ spread: Spread) -> Bool {
        spread.customFrames?.count == spread.placements.count && !spread.placements.isEmpty
    }

    func frames(for spread: Spread) -> [CGRect] {
        if hasCustomFrames(spread), let custom = spread.customFrames { return custom }
        let all = layouts(for: spread)
        guard !all.isEmpty else { return [] }
        return all[((spread.variant % all.count) + all.count) % all.count]
    }

    private func projectChanged() {
        photoIndex = Dictionary(project.photos.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var counts: [UUID: Int] = [:]
        for s in project.spreads { for id in s.allPhotoIDs { counts[id, default: 0] += 1 } }
        if counts != usageCount { usageCount = counts }
        if let id = selectedSpreadID, !project.spreads.contains(where: { $0.id == id }) {
            selectedSpreadID = nil
        }
        if selectedSpreadID == nil {
            selectedSpreadID = project.spreads.first?.id
            selectedPlacementID = nil
        }
        if let pid = selectedPlacementID, selectedPlacement == nil, !project.spreads.isEmpty {
            _ = pid
            selectedPlacementID = nil
        }
        if spreadSelection.count > 1, let spread = selectedSpread {
            let ids = Set(spread.placements.map(\.id))
            let kept = spreadSelection.intersection(ids)
            if kept != spreadSelection {
                spreadSelection = kept
                if let main = selectedPlacementID, !kept.contains(main) { selectedPlacementID = kept.first }
            }
        }
        if !librarySelection.isEmpty {
            let kept = librarySelection.filter { photoIndex[$0] != nil }
            if kept.count != librarySelection.count { librarySelection = kept }
        }
        if layoutCache.count > 500 { layoutCache.removeAll() }
        isDirty = true
        scheduleAutosave()
    }

    // MARK: - Undo

    private func mutate(undoable: Bool = true, _ body: (inout AlbumProject) -> Void) {
        if undoable { pushUndo() }
        body(&project)
    }

    /// Call once at the start of a continuous edit (dragging, sliders), then mutate with undoable: false.
    func pushUndo() {
        undoStack.append(project)
        if undoStack.count > 100 { undoStack.removeFirst() }
        redoStack.removeAll()
        updateUndoFlags()
    }

    func undo() {
        guard let previous = undoStack.popLast() else { return }
        redoStack.append(project)
        project = previous
        updateUndoFlags()
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(project)
        project = next
        updateUndoFlags()
    }

    private func updateUndoFlags() {
        canUndo = !undoStack.isEmpty
        canRedo = !redoStack.isEmpty
    }

    // MARK: - Status

    func showStatus(_ message: String) {
        statusMessage = message
        statusTask?.cancel()
        statusTask = Task {
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { statusMessage = nil }
        }
    }

    // MARK: - Import

    func importWithPanel() {
        let panel = NSOpenPanel()
        panel.message = "Choose photos or folders of photos"
        panel.prompt = "Import"
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image, .folder]
        if panel.runModal() == .OK { importPhotos(from: panel.urls) }
    }

    func importPhotos(from urls: [URL]) {
        guard !urls.isEmpty else { return }
        isImporting = true
        let existing = Set(project.photos.map(\.path))
        Task {
            let found = await Task.detached(priority: .userInitiated) {
                ImageIOHelper.scanPhotos(urls: urls, skipping: existing)
            }.value
            isImporting = false
            let folders = urls.filter { $0.hasDirectoryPath || (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
                .map { $0.standardizedFileURL.path }
            // Each dropped folder becomes a bin; loose files go to a bin named after their own folder.
            func root(of photo: Photo) -> String {
                let path = URL(fileURLWithPath: photo.path).standardizedFileURL.path
                if let f = folders.filter({ path.hasPrefix($0 + "/") }).max(by: { $0.count < $1.count }) { return f }
                return URL(fileURLWithPath: path).deletingLastPathComponent().path
            }
            guard !found.isEmpty else {
                // Dropping a folder again shows its bin.
                if let f = folders.first, let bin = project.bins.first(where: { $0.path == f }) { selectedBinID = bin.id }
                showStatus("No new photos found.")
                return
            }
            var bins = project.bins
            var tagged = found
            var newBinID: UUID?
            for i in tagged.indices {
                let r = root(of: tagged[i])
                if let bin = bins.first(where: { $0.path == r }) {
                    tagged[i].binID = bin.id
                } else {
                    let base = URL(fileURLWithPath: r).lastPathComponent
                    var name = base.isEmpty ? "Photos" : base
                    var n = 2
                    while bins.contains(where: { $0.name == name }) { name = "\(base) \(n)"; n += 1 }
                    let bin = PhotoBin(name: name, path: r)
                    bins.append(bin)
                    tagged[i].binID = bin.id
                }
                if newBinID == nil { newBinID = tagged[i].binID }
            }
            mutate { p in
                p.bins = bins
                p.photos.append(contentsOf: tagged)
                p.photos.sort(by: Photo.chronological)
            }
            // Show the folder that was just added.
            let addedBins = Set(tagged.compactMap(\.binID))
            selectedBinID = addedBins.count == 1 ? newBinID : nil
            let binNote = addedBins.count == 1 ? " into “\(bins.first { $0.id == newBinID }?.name ?? "")”" : " into \(addedBins.count) bins"
            showStatus("Imported \(found.count) photo\(found.count == 1 ? "" : "s")\(binNote).")
        }
    }

    func renameBin(_ id: UUID, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, let i = project.bins.firstIndex(where: { $0.id == id }) else { return }
        mutate { p in p.bins[i].name = trimmed }
    }

    /// Removes a bin and its photos from the album (and from any spreads). Can be undone.
    func removeBin(_ id: UUID) {
        let ids = Set(project.photos.filter { $0.binID == id }.map(\.id))
        mutate { p in
            p.bins.removeAll { $0.id == id }
            p.photos.removeAll { ids.contains($0.id) }
            for i in p.spreads.indices {
                p.spreads[i].placements.removeAll { ids.contains($0.photoID) }
                if let bg = p.spreads[i].background, ids.contains(bg.photoID) { p.spreads[i].background = nil }
            }
        }
        if selectedBinID == id { selectedBinID = nil }
    }

    func removePhotoFromLibrary(_ photoID: UUID) {
        removePhotosFromLibrary([photoID])
    }

    /// Takes photos out of the album and off every spread, as one undo step. Files on disk are not touched.
    func removePhotosFromLibrary(_ photoIDs: Set<UUID>) {
        guard !photoIDs.isEmpty else { return }
        mutate { p in
            p.photos.removeAll { photoIDs.contains($0.id) }
            for i in p.spreads.indices {
                let before = p.spreads[i].placements.count
                p.spreads[i].placements.removeAll { photoIDs.contains($0.photoID) }
                if p.spreads[i].placements.count != before {
                    p.spreads[i].variant = 0
                    p.spreads[i].customFrames = nil
                }
                if let bg = p.spreads[i].background, photoIDs.contains(bg.photoID) { p.spreads[i].background = nil }
            }
        }
        librarySelection.subtract(photoIDs)
        if photoIDs.count > 1 { showStatus("Removed \(photoIDs.count) photos from the album.") }
    }

    // MARK: - Library selection

    /// The photos the library shows right now, in order (bin and Unused filter applied).
    var visibleLibraryPhotos: [Photo] {
        let inBin = selectedBinID.map { b in project.photos.filter { $0.binID == b } } ?? project.photos
        return libraryShowsUnusedOnly ? inBin.filter { (usageCount[$0.id] ?? 0) == 0 } : inBin
    }

    /// Click: select only this photo. ⌘-click: add or remove it. ⇧-click: select the range from the last click.
    @ObservationIgnored private var pendingLibraryCollapse: Task<Void, Never>?

    func clickLibraryPhoto(_ id: UUID, modifiers: NSEvent.ModifierFlags) {
        keyboardArea = .library
        // A "tap" while the button is still held is the start of a drag, not a click: keep the selection.
        if NSEvent.pressedMouseButtons & 1 != 0 { return }
        if modifiers.contains(.shift), let anchor = libraryAnchor {
            let ids = visibleLibraryPhotos.map(\.id)
            if let a = ids.firstIndex(of: anchor), let b = ids.firstIndex(of: id) {
                let range = Set(ids[min(a, b)...max(a, b)])
                librarySelection = modifiers.contains(.command) ? librarySelection.union(range) : range
                return
            }
        }
        pendingLibraryCollapse?.cancel()
        if modifiers.contains(.command) {
            if librarySelection.contains(id) { librarySelection.remove(id) } else { librarySelection.insert(id) }
        } else if librarySelection.contains(id), librarySelection.count > 1 {
            // A plain click on a photo inside a multi-selection narrows it to that photo, but only once
            // it is clear this isn't the first click of a double-click, which adds the whole selection.
            pendingLibraryCollapse = Task { [weak self] in
                try? await Task.sleep(for: .seconds(NSEvent.doubleClickInterval))
                guard !Task.isCancelled else { return }
                self?.librarySelection = [id]
            }
        } else {
            librarySelection = [id]
        }
        libraryAnchor = id
    }

    /// Double-click on a library photo: adds it, or the whole selection it belongs to, to the current spread.
    func doubleClickLibraryPhoto(_ id: UUID) {
        pendingLibraryCollapse?.cancel()
        pendingLibraryCollapse = nil
        addPhotosToCurrentSpread(libraryPhotosActedOn(id))
    }

    /// Escape: clears the library selection when the library is in use, otherwise deselects the spread photo.
    var canDeselect: Bool {
        (keyboardArea == .library && !librarySelection.isEmpty) || selectedPlacementID != nil
    }

    func deselect() {
        if keyboardArea == .library, !librarySelection.isEmpty { clearLibrarySelection() } else { selectedPlacementID = nil }
    }

    func selectAllLibraryPhotos() {
        keyboardArea = .library
        librarySelection = Set(visibleLibraryPhotos.map(\.id))
    }

    func clearLibrarySelection() {
        librarySelection = []
        libraryAnchor = nil
    }

    /// The photos a drag or menu command on `id` acts on: the whole selection if `id` is part of it.
    func libraryPhotosActedOn(_ id: UUID) -> [UUID] {
        guard librarySelection.contains(id), librarySelection.count > 1 else { return [id] }
        return visibleLibraryPhotos.map(\.id).filter { librarySelection.contains($0) }
    }

    // MARK: - Spread selection

    /// Click: select only this photo. ⌘- or ⇧-click: add it to the selection or take it out.
    func clickPlacement(_ id: UUID, isBackground: Bool, modifiers: NSEvent.ModifierFlags) {
        keyboardArea = .spread
        guard !isBackground, modifiers.contains(.command) || modifiers.contains(.shift) else {
            selectedPlacementID = id
            return
        }
        if spreadSelection.contains(id) {
            spreadSelection.remove(id)
            if selectedPlacementID == id || selectedPlacementID == nil {
                selectedPlacementID = orderedSpreadSelection.first
            }
        } else {
            // Backgrounds are never part of a group.
            if let bg = selectedSpread?.background?.id { spreadSelection.remove(bg) }
            spreadSelection.insert(id)
            selectedPlacementID = id
        }
    }

    /// Selected photos in frame order (without the background).
    var orderedSpreadSelection: [UUID] {
        (selectedSpread?.placements ?? []).map(\.id).filter { spreadSelection.contains($0) }
    }

    /// Frame indices of the selected photos on `spread`.
    func selectedFrameIndices(_ spread: Spread) -> [Int] {
        guard spread.id == selectedSpreadID else { return [] }
        return spread.placements.indices.filter { spreadSelection.contains(spread.placements[$0].id) }
    }

    func selectAllOnSpread() {
        guard let spread = selectedSpread, !spread.placements.isEmpty else { return }
        keyboardArea = .spread
        spreadSelection = Set(spread.placements.map(\.id))
        if selectedPlacementID == nil || !spreadSelection.contains(selectedPlacementID!) {
            selectedPlacementID = spread.placements.first?.id
        }
    }

    /// Selects the photos whose frames touch `rect` (inches); with `adding`, keeps the current selection.
    func selectFrames(in rect: CGRect, on spread: Spread, adding base: Set<UUID>) {
        keyboardArea = .spread
        let frames = self.frames(for: spread)
        let hits = zip(spread.placements, frames).filter { $0.1.intersects(rect) }.map(\.0.id)
        let next = base.union(hits)
        spreadSelection = next
        if next.isEmpty { selectedPlacementID = nil; return }
        if let main = selectedPlacementID, next.contains(main) { return }
        selectedPlacementID = spread.placements.first { next.contains($0.id) }?.id
    }

    /// Removes several photos from a spread as one undo step.
    func removePlacements(spreadID: UUID, _ ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        mutate { p in
            guard let si = p.spreads.firstIndex(where: { $0.id == spreadID }) else { return }
            if let bg = p.spreads[si].background, ids.contains(bg.id) { p.spreads[si].background = nil }
            p.spreads[si].placements.removeAll { ids.contains($0.id) }
            p.spreads[si].variant = 0
            p.spreads[si].customFrames = nil
        }
        selectedPlacementID = nil
    }

    // MARK: - Keyboard

    /// Delete and ⌘A act on the library or the spread, depending on where the user last clicked.
    /// Text fields and sheets keep their usual behaviour.
    private func installKeyMonitor() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            MainActor.assumeIsolated {
                AlbumStore.current?.handleKey(event) == true ? nil : event
            }
        }
    }

    private func handleKey(_ event: NSEvent) -> Bool {
        guard let window = event.window, window === NSApp.mainWindow, window.attachedSheet == nil,
              NSApp.modalWindow == nil, !(window.firstResponder is NSText) else { return false }
        let mods = event.modifierFlags.intersection([.command, .option, .control, .shift])
        let deleteKey = event.keyCode == 51 || event.keyCode == 117   // Delete, Forward Delete
        if deleteKey, mods.isEmpty || mods == .command {
            if keyboardArea == .library, !librarySelection.isEmpty {
                removePhotosFromLibrary(librarySelection)
                return true
            }
            if let spread = selectedSpread, spreadSelection.count > 1 {
                removePlacements(spreadID: spread.id, spreadSelection)
                return true
            }
            if let spread = selectedSpread, let id = selectedPlacementID {
                removePlacement(spreadID: spread.id, placementID: id)
                return true
            }
            return false
        }
        if mods == .command, event.charactersIgnoringModifiers?.lowercased() == "a" {
            if keyboardArea == .library { selectAllLibraryPhotos(); return true }
            if selectedSpread?.placements.isEmpty == false { selectAllOnSpread(); return true }
            return false
        }
        return false
    }

    // MARK: - Auto design

    func autoDesign() {
        let remaining = project.photos.filter { (usageCount[$0.id] ?? 0) == 0 }
        guard !remaining.isEmpty else {
            showStatus(project.photos.isEmpty ? "Import some photos first." : "All photos are already placed.")
            return
        }
        let target = project.settings.photosPerSpread
        let pattern = target <= 1 ? [1] : [target, target - 1, min(target + 1, Spread.maxPhotos), target]
        var newSpreads: [Spread] = []
        var i = 0, step = 0
        while i < remaining.count {
            var size = min(max(1, pattern[step % pattern.count]), remaining.count - i)
            // Don't leave a single photo alone at the end when designing multi-photo spreads.
            // Never go over the per-spread limit: take one fewer instead, leaving two.
            if target > 2, remaining.count - (i + size) == 1 {
                size += size < Spread.maxPhotos ? 1 : -1
            }
            let chunk = remaining[i..<(i + size)]
            newSpreads.append(Spread(placements: chunk.map { Placement(photoID: $0.id) }))
            i += size
            step += 1
        }
        mutate { $0.spreads.append(contentsOf: newSpreads) }
        selectedSpreadID = newSpreads.first?.id
        selectedPlacementID = nil
        showStatus("Created \(newSpreads.count) spread\(newSpreads.count == 1 ? "" : "s").")
    }

    // MARK: - Spreads

    func selectSpread(_ id: UUID) {
        if selectedSpreadID != id { selectedPlacementID = nil }
        selectedSpreadID = id
    }

    func selectAdjacentSpread(_ delta: Int) {
        guard !project.spreads.isEmpty else { return }
        let idx = selectedSpreadIndex ?? 0
        let next = min(max(idx + delta, 0), project.spreads.count - 1)
        selectSpread(project.spreads[next].id)
    }

    func addEmptySpread() {
        let spread = Spread()
        let insertAt = selectedSpreadIndex.map { $0 + 1 } ?? project.spreads.count
        mutate { $0.spreads.insert(spread, at: insertAt) }
        selectSpread(spread.id)
    }

    func deleteSpread(_ id: UUID) {
        let idx = project.spreads.firstIndex { $0.id == id }
        mutate { $0.spreads.removeAll { $0.id == id } }
        if let idx, !project.spreads.isEmpty {
            selectSpread(project.spreads[min(idx, project.spreads.count - 1)].id)
        }
    }

    func moveSpread(_ id: UUID, by delta: Int) {
        guard let i = project.spreads.firstIndex(where: { $0.id == id }) else { return }
        let j = i + delta
        guard project.spreads.indices.contains(j) else { return }
        mutate { $0.spreads.swapAt(i, j) }
    }

    func shuffleLayout(_ spreadID: UUID, by delta: Int) {
        guard let i = project.spreads.firstIndex(where: { $0.id == spreadID }) else { return }
        let count = layouts(for: project.spreads[i]).count
        guard count > 1 else { return }
        mutate { p in
            let v = p.spreads[i].variant + delta
            p.spreads[i].variant = ((v % count) + count) % count
            p.spreads[i].customFrames = nil
        }
    }

    func chooseLayout(_ spreadID: UUID, index: Int) {
        guard let i = project.spreads.firstIndex(where: { $0.id == spreadID }) else { return }
        mutate { p in
            p.spreads[i].variant = index
            p.spreads[i].customFrames = nil
        }
    }

    func setPageMode(_ spreadID: UUID, _ mode: PageMode) {
        guard let i = project.spreads.firstIndex(where: { $0.id == spreadID }),
              project.spreads[i].pageMode != mode else { return }
        mutate { p in
            p.spreads[i].pageMode = mode
            p.spreads[i].variant = 0
            p.spreads[i].customFrames = nil
        }
    }

    func resetCustomFrames(_ spreadID: UUID) {
        guard let i = project.spreads.firstIndex(where: { $0.id == spreadID }) else { return }
        mutate { $0.spreads[i].customFrames = nil }
    }

    /// Starts a resize/move: records undo and returns the frames the edit starts from.
    func beginFrameEdit(_ spreadID: UUID) -> [CGRect]? {
        guard let spread = project.spreads.first(where: { $0.id == spreadID }) else { return nil }
        pushUndo()
        return frames(for: spread)
    }

    func setCustomFrames(_ spreadID: UUID, _ frames: [CGRect]) {
        guard let i = project.spreads.firstIndex(where: { $0.id == spreadID }),
              frames.count == project.spreads[i].placements.count else { return }
        mutate(undoable: false) { $0.spreads[i].customFrames = frames }
    }

    func shuffleCurrent(_ delta: Int) {
        if let id = selectedSpreadID { shuffleLayout(id, by: delta) }
    }

    // MARK: - Placements

    func addPhotos(_ photoIDs: [UUID], to spreadID: UUID) {
        guard let i = project.spreads.firstIndex(where: { $0.id == spreadID }) else { return }
        let already = Set(project.spreads[i].allPhotoIDs)
        var ids = photoIDs.filter { !already.contains($0) && photoIndex[$0] != nil }
        let room = Spread.maxPhotos - project.spreads[i].placements.count
        if ids.count > room {
            showStatus("A spread can hold up to \(Spread.maxPhotos) photos.")
            ids = Array(ids.prefix(max(room, 0)))
        }
        guard !ids.isEmpty else { return }
        mutate { p in
            p.spreads[i].placements.append(contentsOf: ids.map { Placement(photoID: $0) })
            p.spreads[i].variant = 0
            p.spreads[i].customFrames = nil
        }
    }

    func addPhotoToCurrentSpread(_ photoID: UUID) {
        addPhotosToCurrentSpread([photoID])
    }

    func addPhotosToCurrentSpread(_ photoIDs: [UUID]) {
        guard !photoIDs.isEmpty else { return }
        if selectedSpreadID == nil { addEmptySpread() }
        if let id = selectedSpreadID { addPhotos(photoIDs, to: id) }
    }

    /// Puts a photo into an existing frame. If the photo is already elsewhere on the same spread, the two swap.
    func replacePhoto(spreadID: UUID, placementID: UUID, with photoID: UUID) {
        guard let si = project.spreads.firstIndex(where: { $0.id == spreadID }),
              let pi = project.spreads[si].placements.firstIndex(where: { $0.id == placementID }) else { return }
        mutate { p in
            let old = p.spreads[si].placements[pi].photoID
            if let other = p.spreads[si].placements.firstIndex(where: { $0.photoID == photoID }) {
                p.spreads[si].placements[other].photoID = old
                p.spreads[si].placements[other].focusX = 0.5
                p.spreads[si].placements[other].focusY = 0.5
            }
            p.spreads[si].placements[pi] = Placement(id: placementID, photoID: photoID)
        }
    }

    func removePlacement(spreadID: UUID, placementID: UUID) {
        mutate { p in
            guard let si = p.spreads.firstIndex(where: { $0.id == spreadID }) else { return }
            if p.spreads[si].background?.id == placementID {
                p.spreads[si].background = nil
                p.spreads[si].variant = 0
                p.spreads[si].customFrames = nil
                return
            }
            p.spreads[si].placements.removeAll { $0.id == placementID }
            p.spreads[si].variant = 0
            p.spreads[si].customFrames = nil
        }
        if selectedPlacementID == placementID { selectedPlacementID = nil }
    }

    func swapPlacement(spreadID: UUID, placementID: UUID, by delta: Int) {
        guard let si = project.spreads.firstIndex(where: { $0.id == spreadID }),
              let pi = project.spreads[si].placements.firstIndex(where: { $0.id == placementID }) else { return }
        let pj = pi + delta
        guard project.spreads[si].placements.indices.contains(pj) else { return }
        mutate { $0.spreads[si].placements.swapAt(pi, pj) }
    }

    /// Swaps two photos on a spread: each takes the other's frame, keeping its own crop and style.
    /// The frames stay where they are, even when an automatic layout would pick a new arrangement
    /// for the new photo order.
    func swapPlacements(spreadID: UUID, _ a: Int, _ b: Int, undoable: Bool = true) {
        guard a != b, let si = project.spreads.firstIndex(where: { $0.id == spreadID }),
              project.spreads[si].placements.indices.contains(a),
              project.spreads[si].placements.indices.contains(b) else { return }
        let before = frames(for: project.spreads[si])
        mutate(undoable: undoable) { $0.spreads[si].placements.swapAt(a, b) }
        if before.count == project.spreads[si].placements.count, frames(for: project.spreads[si]) != before {
            mutate(undoable: false) { $0.spreads[si].customFrames = before }
        }
    }

    /// Moves a photo to the previous/next spread, creating a new spread at the end if needed.
    func movePlacement(spreadID: UUID, placementID: UUID, toSpreadOffset delta: Int) {
        guard let si = project.spreads.firstIndex(where: { $0.id == spreadID }),
              let placement = project.spreads[si].placements.first(where: { $0.id == placementID }) else { return }
        let target = si + delta
        guard target >= 0 else { return }
        if target < project.spreads.count, project.spreads[target].placements.count >= Spread.maxPhotos {
            showStatus("That spread already has \(Spread.maxPhotos) photos.")
            return
        }
        mutate { p in
            p.spreads[si].placements.removeAll { $0.id == placementID }
            p.spreads[si].variant = 0
            p.spreads[si].customFrames = nil
            if target >= p.spreads.count { p.spreads.append(Spread()) }
            p.spreads[target].placements.append(placement)
            p.spreads[target].variant = 0
            p.spreads[target].customFrames = nil
        }
        selectedSpreadID = project.spreads[target].id
        selectedPlacementID = placementID
    }

    func updatePlacement(spreadID: UUID, placementID: UUID, undoable: Bool = true, _ change: (inout Placement) -> Void) {
        if let si = project.spreads.firstIndex(where: { $0.id == spreadID }),
           project.spreads[si].background?.id == placementID {
            mutate(undoable: undoable) { p in
                if var bg = p.spreads[si].background { change(&bg); p.spreads[si].background = bg }
            }
            return
        }
        guard let si = project.spreads.firstIndex(where: { $0.id == spreadID }),
              let pi = project.spreads[si].placements.firstIndex(where: { $0.id == placementID }) else { return }
        mutate(undoable: undoable) { change(&$0.spreads[si].placements[pi]) }
    }

    func applySettings(_ settings: AlbumSettings) {
        let s = settings.sanitized()
        let old = project.settings
        guard s != old else { return }
        let geometryChanged = s.layoutKey != old.layoutKey
            || s.startsWith != old.startsWith || s.endsWith != old.endsWith
        mutate { p in
            p.settings = s
            // Hand-edited frames were made for the old page size, so go back to generated layouts.
            if geometryChanged {
                for i in p.spreads.indices { p.spreads[i].customFrames = nil }
            }
        }
    }

    // MARK: - Files

    func newAlbum(settings: AlbumSettings) {
        pushUndo()
        project = AlbumProject(settings: settings.sanitized())
        currentFileURL = nil
        selectedSpreadID = nil
        selectedPlacementID = nil
        clearLibrarySelection()
        selectedBinID = nil
        isDirty = false
    }

    func save() {
        if let url = currentFileURL { write(to: url) } else { saveAs() }
    }

    func saveAs() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [Self.fileType]
        panel.nameFieldStringValue = (currentFileURL?.deletingPathExtension().lastPathComponent ?? "My Album") + ".spreadbook"
        if panel.runModal() == .OK, let url = panel.url {
            write(to: url)
        }
    }

    private func write(to url: URL) {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(project).write(to: url, options: .atomic)
            currentFileURL = url
            isDirty = false
            writeAutosaveNow()
            showStatus("Saved \(url.lastPathComponent).")
        } catch {
            alertMessage = "Couldn't save the album: \(error.localizedDescription)"
        }
    }

    func openWithPanel() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [Self.fileType]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url { openAfterConfirming(url) }
    }

    /// Opens an album, first offering to save unsaved changes to the current one.
    func openAfterConfirming(_ url: URL) {
        if confirmDiscardChanges() { open(url) }
    }

    /// Asks whether to save unsaved work before it is replaced. Returns false to cancel.
    func confirmDiscardChanges() -> Bool {
        guard isDirty, !(project.photos.isEmpty && project.spreads.isEmpty) else { return true }
        let alert = NSAlert()
        alert.messageText = "Do you want to save the changes to “\(currentFileURL?.deletingPathExtension().lastPathComponent ?? "Untitled Album")”?"
        alert.informativeText = "Your changes will be lost if you don't save them."
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Don't Save")
        switch alert.runModal() {
        case .alertFirstButtonReturn:
            save()
            return !isDirty   // Save As was cancelled or failed: keep the current album open.
        case .alertThirdButtonReturn:
            return true
        default:
            return false
        }
    }

    func open(_ url: URL) {
        do {
            let loaded = try JSONDecoder().decode(AlbumProject.self, from: Data(contentsOf: url))
            undoStack.removeAll(); redoStack.removeAll(); updateUndoFlags()
            selectedSpreadID = nil
            selectedPlacementID = nil
            clearLibrarySelection()
            selectedBinID = nil
            project = loaded
            currentFileURL = url
            isDirty = false
            let missing = project.photos.filter { !FileManager.default.fileExists(atPath: $0.path) }.count
            if missing > 0 {
                alertMessage = "\(missing) photo\(missing == 1 ? " was" : "s were") not found at their original location. They will show a warning icon and be left out of the export."
            }
        } catch {
            alertMessage = "Couldn't open the album: \(error.localizedDescription)"
        }
    }

    // MARK: - Autosave

    private static var autosaveURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(AppDataFolder.name, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("autosave.json")
    }

    private func scheduleAutosave() {
        autosaveTask?.cancel()
        autosaveTask = Task {
            try? await Task.sleep(for: .seconds(1))
            if !Task.isCancelled { writeAutosaveNow() }
        }
    }

    func writeAutosaveNow() {
        let state = AutosaveState(project: project, filePath: currentFileURL?.path, dirty: isDirty)
        if let data = try? JSONEncoder().encode(state) {
            try? data.write(to: Self.autosaveURL, options: .atomic)
        }
    }

    // MARK: - Export

    func exportWithPanel() {
        guard !project.spreads.isEmpty else {
            alertMessage = "There are no spreads to export yet. Import photos and use Auto Design first."
            return
        }
        showExport = true
    }

    /// One file (or PDF page) to export.
    struct ExportJob: Sendable {
        let spread: Spread
        let frames: [CGRect]
        let side: PageMode?
        let name: String
    }

    /// The files an export will produce, in album order.
    func exportJobs(_ options: ExportOptions) -> [ExportJob] {
        let indices = options.allSpreads ? Array(project.spreads.indices)
            : (SpreadRange.parse(options.range, count: project.spreads.count) ?? [])
        var jobs: [ExportJob] = []
        var page = 0
        // Page numbers count every page of the album, so single-page files are named like the printed book.
        var firstPage: [Int: Int] = [:]
        for (i, spread) in project.spreads.enumerated() {
            firstPage[i] = page + 1
            page += forcedSide(spread) == nil ? 2 : 1
        }
        for i in indices {
            let spread = project.spreads[i]
            let frames = frames(for: spread)
            let forced = forcedSide(spread)
            if options.singlePages {
                let sides: [PageMode] = forced.map { [$0] } ?? [.left, .right]
                for (k, side) in sides.enumerated() {
                    let n = (firstPage[i] ?? 1) + k
                    jobs.append(ExportJob(spread: spread, frames: frames, side: side,
                                          name: String(format: "Page-%03d", n)))
                }
            } else {
                let name = forced == nil ? String(format: "Spread-%02d", i + 1)
                    : String(format: "Spread-%02d-%@-page", i + 1, forced == .left ? "left" : "right")
                jobs.append(ExportJob(spread: spread, frames: frames, side: forced, name: name))
            }
        }
        return jobs
    }

    func export(_ options: ExportOptions) {
        let jobs = exportJobs(options)
        guard !jobs.isEmpty, let folder = options.folder else { return }
        options.saveAsDefaults()
        let settings = project.settings
        let photos = photoIndex
        let title = currentFileURL?.deletingPathExtension().lastPathComponent ?? "Album"
        exportProgress = 0
        Task {
            var failures = 0
            let pdfURL = folder.appendingPathComponent("\(title).pdf")
            let pdf = options.format == .pdf
                ? PDFAlbumWriter(url: pdfURL, dpi: settings.dpi, quality: options.jpegQuality, title: title) : nil
            if options.format == .pdf && pdf == nil { failures = jobs.count }
            for (n, job) in jobs.enumerated() where options.format != .pdf || pdf != nil {
                let url = folder.appendingPathComponent("\(job.name).\(options.format.fileExtension)")
                let image = await Task.detached(priority: .userInitiated) {
                    Exporter.render(job.spread, frames: job.frames, photos: photos, settings: settings, side: job.side)
                }.value
                var ok = false
                if let image {
                    if let pdf {
                        ok = pdf.add(image)
                    } else {
                        let format = options.format, quality = options.jpegQuality
                        ok = await Task.detached(priority: .userInitiated) {
                            Exporter.write(image, format: format, quality: quality, dpi: settings.dpi, to: url)
                        }.value
                    }
                }
                if !ok { failures += 1 }
                exportProgress = Double(n + 1) / Double(jobs.count)
            }
            pdf?.close()
            exportProgress = nil
            let what = options.singlePages ? "page" : "spread"
            if failures == 0 {
                showStatus("Exported \(jobs.count) \(what)\(jobs.count == 1 ? "" : "s").")
                if options.format == .pdf {
                    NSWorkspace.shared.activateFileViewerSelecting([pdfURL])
                } else {
                    NSWorkspace.shared.open(folder)
                }
            } else {
                alertMessage = "\(failures) \(what)\(failures == 1 ? "" : "s") could not be exported. Check that the folder can be written to."
            }
        }
    }
}
