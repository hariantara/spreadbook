import Foundation
import CoreGraphics

struct Photo: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var path: String
    var pixelWidth: Int
    var pixelHeight: Int
    var captureDate: Date?
    /// The bin (imported folder) this photo belongs to.
    var binID: UUID?

    var url: URL { URL(fileURLWithPath: path) }
    var fileName: String { url.lastPathComponent }
    var aspect: Double { Double(max(pixelWidth, 1)) / Double(max(pixelHeight, 1)) }

    static func chronological(_ a: Photo, _ b: Photo) -> Bool {
        switch (a.captureDate, b.captureDate) {
        case let (x?, y?) where x != y: return x < y
        case (_?, nil): return true
        case (nil, _?): return false
        default: return a.fileName.localizedStandardCompare(b.fileName) == .orderedAscending
        }
    }
}

/// A frame being dragged over another one to swap them. Points are in the spread canvas's coordinates.
/// Which part of the window Delete and ⌘A apply to.
enum KeyboardArea { case library, spread }

/// Photos dragged out of the library. Several photos travel as one string of IDs, one per line.
enum PhotoDrag {
    static func payload(_ ids: [UUID]) -> String { ids.map(\.uuidString).joined(separator: "\n") }

    static func ids(from items: [String]) -> [UUID] {
        var seen = Set<UUID>()
        return items.flatMap { $0.split(whereSeparator: \.isNewline) }
            .compactMap { UUID(uuidString: String($0).trimmingCharacters(in: .whitespaces)) }
            .filter { seen.insert($0).inserted }
    }
}

struct SwapDrag: Equatable {
    var spreadID: UUID
    var source: Int
    var target: Int?
    var location: CGPoint
}

/// A photo placed on a spread. Focus (0...1) chooses which part of the photo stays visible when cropped.
struct Placement: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var photoID: UUID
    var focusX: Double = 0.5
    var focusY: Double = 0.5
    var zoom: Double = 1.0
    /// Rotation of the photo inside its frame, in degrees (clockwise).
    var angle: Double = 0
    var opacity: Double = 1
    /// Border width and corner radius in points (1/72 inch).
    var borderWidth: Double = 0
    var borderColor: RGBColor = RGBColor(r: 0, g: 0, b: 0)
    var cornerRadius: Double = 0
    /// Tone adjustments, -100...100 (0 = unchanged). Saturation -100 is black and white.
    var brightness: Double = 0
    var contrast: Double = 0
    var saturation: Double = 0

    init(id: UUID = UUID(), photoID: UUID) {
        self.id = id
        self.photoID = photoID
    }

    private enum CodingKeys: String, CodingKey {
        case id, photoID, focusX, focusY, zoom, angle, opacity, borderWidth, borderColor, cornerRadius
        case brightness, contrast, saturation
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        photoID = try c.decode(UUID.self, forKey: .photoID)
        focusX = try c.decodeIfPresent(Double.self, forKey: .focusX) ?? 0.5
        focusY = try c.decodeIfPresent(Double.self, forKey: .focusY) ?? 0.5
        zoom = try c.decodeIfPresent(Double.self, forKey: .zoom) ?? 1
        angle = try c.decodeIfPresent(Double.self, forKey: .angle) ?? 0
        opacity = try c.decodeIfPresent(Double.self, forKey: .opacity) ?? 1
        borderWidth = try c.decodeIfPresent(Double.self, forKey: .borderWidth) ?? 0
        borderColor = try c.decodeIfPresent(RGBColor.self, forKey: .borderColor) ?? RGBColor(r: 0, g: 0, b: 0)
        cornerRadius = try c.decodeIfPresent(Double.self, forKey: .cornerRadius) ?? 0
        brightness = try c.decodeIfPresent(Double.self, forKey: .brightness) ?? 0
        contrast = try c.decodeIfPresent(Double.self, forKey: .contrast) ?? 0
        saturation = try c.decodeIfPresent(Double.self, forKey: .saturation) ?? 0
    }

    var hasToneAdjustments: Bool { brightness != 0 || contrast != 0 || saturation != 0 }

    /// Values used for both the screen (SwiftUI) and export (Core Image color controls).
    var brightnessAmount: Double { brightness / 100 * 0.3 }
    var contrastAmount: Double { 1 + contrast / 100 * 0.5 }
    var saturationAmount: Double { 1 + saturation / 100 }

    /// Resets crop, rotation, look and tone, keeping the photo.
    func resetDesign() -> Placement { Placement(id: id, photoID: photoID) }
}

enum PageMode: String, Codable, CaseIterable, Identifiable {
    case auto, both, left, right, full
    var id: String { rawValue }
    var title: String {
        switch self {
        case .auto: return "Auto"
        case .both: return "Both Pages"
        case .left: return "Left Page Only"
        case .right: return "Right Page Only"
        case .full: return "Across Spread"
        }
    }
}

struct Spread: Identifiable, Codable, Equatable {
    static let maxPhotos = 14

    var id: UUID = UUID()
    var placements: [Placement] = []
    /// Which of the generated layouts is used for this spread.
    var variant: Int = 0
    /// Which page(s) the photos go on.
    var pageMode: PageMode = .auto
    /// Frames the user resized or moved by hand (inches). Overrides the generated layout while
    /// it has one frame per placement.
    var customFrames: [CGRect]?
    /// A photo filling the whole spread behind the other photos.
    var background: Placement?

    init(id: UUID = UUID(), placements: [Placement] = [], variant: Int = 0,
         pageMode: PageMode = .auto, customFrames: [CGRect]? = nil, background: Placement? = nil) {
        self.id = id
        self.placements = placements
        self.variant = variant
        self.pageMode = pageMode
        self.customFrames = customFrames
        self.background = background
    }

    private enum CodingKeys: String, CodingKey { case id, placements, variant, pageMode, customFrames, background }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        placements = try c.decodeIfPresent([Placement].self, forKey: .placements) ?? []
        variant = try c.decodeIfPresent(Int.self, forKey: .variant) ?? 0
        pageMode = try c.decodeIfPresent(PageMode.self, forKey: .pageMode) ?? .auto
        customFrames = try c.decodeIfPresent([CGRect].self, forKey: .customFrames)
        background = try c.decodeIfPresent(Placement.self, forKey: .background)
    }

    /// Photos used on this spread, background included.
    var allPhotoIDs: [UUID] { placements.map(\.photoID) + (background.map { [$0.photoID] } ?? []) }
}

struct RGBColor: Codable, Hashable {
    var r: Double, g: Double, b: Double
    static let white = RGBColor(r: 1, g: 1, b: 1)
    var cgColor: CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: 1) }
}

enum LengthUnit: String, Codable, CaseIterable, Identifiable {
    case inches = "in", centimeters = "cm", pixels = "px"
    var id: String { rawValue }

    func fromInches(_ v: Double, dpi: Double) -> Double {
        switch self {
        case .inches: return v
        case .centimeters: return v * 2.54
        case .pixels: return v * dpi
        }
    }

    func toInches(_ v: Double, dpi: Double) -> Double {
        switch self {
        case .inches: return v
        case .centimeters: return v / 2.54
        case .pixels: return v / max(dpi, 1)
        }
    }

    func format(_ inches: Double, dpi: Double) -> String {
        let v = fromInches(inches, dpi: dpi)
        let digits = self == .pixels ? 0 : 2
        return "\(v.formatted(.number.precision(.fractionLength(0...digits)))) \(rawValue)"
    }
}

/// Color profile embedded in exported files.
enum ColorProfile: String, Codable, CaseIterable, Identifiable {
    case sRGB, adobeRGB, displayP3
    var id: String { rawValue }
    var title: String {
        switch self {
        case .sRGB: return "sRGB"
        case .adobeRGB: return "Adobe RGB (1998)"
        case .displayP3: return "Display P3"
        }
    }
    var colorSpace: CGColorSpace {
        switch self {
        case .sRGB: return CGColorSpace(name: CGColorSpace.sRGB)!
        case .adobeRGB: return CGColorSpace(name: CGColorSpace.adobeRGB1998)!
        case .displayP3: return CGColorSpace(name: CGColorSpace.displayP3)!
        }
    }
}

/// Whether the first/last spread of the album is a full spread or a single page
/// (the other side being the inside of the cover).
enum SpreadEnd: String, Codable, CaseIterable, Identifiable {
    case fullSpread, singlePage
    var id: String { rawValue }
    var title: String { self == .fullSpread ? "Full spread" : "Single page" }
}

/// Album specifications. All lengths are stored in inches.
///
/// `pageWidth`/`pageHeight` are the finished (trimmed) page size. The exported file is the spread
/// plus the trim on each outer edge. The safe zone is measured inwards from the trim line;
/// photos are laid out inside it.
struct AlbumSettings: Codable, Hashable {
    var pageWidth: Double = 12
    var pageHeight: Double = 12
    var dpi: Double = 300
    var units: LengthUnit = .inches
    var colorProfile: ColorProfile = .sRGB

    var safeOuter: Double = 0.5
    var safeTopBottom: Double = 0.5
    var safeInside: Double = 0.5

    var trimOuter: Double = 0.125
    var trimTopBottom: Double = 0.125
    var trimInside: Double = 0

    var startsWith: SpreadEnd = .fullSpread
    var endsWith: SpreadEnd = .fullSpread

    var gap: Double = 0.15
    /// When false, layouts may run across the center fold ("full spread" layouts).
    var avoidGutter: Bool = true
    /// Edge to edge: layouts ignore the safe zone and the space between photos and always crop to
    /// fill, so photos cover the whole spread (and are extended over the trim when exported).
    var fillSpread: Bool = false
    var photosPerSpread: Int = 3
    var background: RGBColor = .white

    var spreadSize: CGSize { CGSize(width: pageWidth * 2, height: pageHeight) }

    /// The space actually left between photos (none when the spread is filled edge to edge).
    var effectiveGap: Double { fillSpread ? 0 : gap }

    /// Size of the exported spread file, trim included.
    var outputWidth: Double { pageWidth * 2 + trimOuter * 2 }
    var outputHeight: Double { pageHeight + trimTopBottom * 2 }

    /// Space kept free on each side of the fold.
    var insideMargin: Double { safeInside + trimInside }

    /// A key that changes whenever the generated layouts would change.
    var layoutKey: String {
        "\(pageWidth)|\(pageHeight)|\(safeOuter)|\(safeTopBottom)|\(insideMargin)|\(gap)|\(avoidGutter)|\(fillSpread)"
    }

    init() {}

    private enum CodingKeys: String, CodingKey {
        case pageWidth, pageHeight, dpi, units, colorProfile, safeOuter, safeTopBottom, safeInside
        case trimOuter, trimTopBottom, trimInside, startsWith, endsWith
        case gap, avoidGutter, fillSpread, photosPerSpread, background
    }
    private enum LegacyKeys: String, CodingKey { case margin, bleed }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let legacy = try decoder.container(keyedBy: LegacyKeys.self)
        let d = AlbumSettings()
        let margin = try legacy.decodeIfPresent(Double.self, forKey: .margin)
        let bleed = try legacy.decodeIfPresent(Double.self, forKey: .bleed)
        pageWidth = try c.decodeIfPresent(Double.self, forKey: .pageWidth) ?? d.pageWidth
        pageHeight = try c.decodeIfPresent(Double.self, forKey: .pageHeight) ?? d.pageHeight
        dpi = try c.decodeIfPresent(Double.self, forKey: .dpi) ?? d.dpi
        units = try c.decodeIfPresent(LengthUnit.self, forKey: .units) ?? d.units
        colorProfile = try c.decodeIfPresent(ColorProfile.self, forKey: .colorProfile) ?? d.colorProfile
        safeOuter = try c.decodeIfPresent(Double.self, forKey: .safeOuter) ?? margin ?? d.safeOuter
        safeTopBottom = try c.decodeIfPresent(Double.self, forKey: .safeTopBottom) ?? margin ?? d.safeTopBottom
        safeInside = try c.decodeIfPresent(Double.self, forKey: .safeInside) ?? margin ?? d.safeInside
        trimOuter = try c.decodeIfPresent(Double.self, forKey: .trimOuter) ?? bleed ?? d.trimOuter
        trimTopBottom = try c.decodeIfPresent(Double.self, forKey: .trimTopBottom) ?? bleed ?? d.trimTopBottom
        trimInside = try c.decodeIfPresent(Double.self, forKey: .trimInside) ?? d.trimInside
        startsWith = try c.decodeIfPresent(SpreadEnd.self, forKey: .startsWith) ?? d.startsWith
        endsWith = try c.decodeIfPresent(SpreadEnd.self, forKey: .endsWith) ?? d.endsWith
        gap = try c.decodeIfPresent(Double.self, forKey: .gap) ?? d.gap
        avoidGutter = try c.decodeIfPresent(Bool.self, forKey: .avoidGutter) ?? d.avoidGutter
        fillSpread = try c.decodeIfPresent(Bool.self, forKey: .fillSpread) ?? d.fillSpread
        photosPerSpread = try c.decodeIfPresent(Int.self, forKey: .photosPerSpread) ?? d.photosPerSpread
        background = try c.decodeIfPresent(RGBColor.self, forKey: .background) ?? d.background
    }

    func sanitized() -> AlbumSettings {
        var s = self
        func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double { v.isFinite ? min(max(v, lo), hi) : lo }
        s.pageWidth = clamp(s.pageWidth, 2, 40)
        s.pageHeight = clamp(s.pageHeight, 2, 40)
        s.dpi = clamp(s.dpi, 72, 1200)
        let maxSafe = min(s.pageWidth, s.pageHeight) / 4
        s.safeOuter = clamp(s.safeOuter, 0, maxSafe)
        s.safeTopBottom = clamp(s.safeTopBottom, 0, maxSafe)
        s.safeInside = clamp(s.safeInside, 0, maxSafe)
        s.trimOuter = clamp(s.trimOuter, 0, 2)
        s.trimTopBottom = clamp(s.trimTopBottom, 0, 2)
        s.trimInside = clamp(s.trimInside, 0, maxSafe)
        s.gap = clamp(s.gap, 0, 2)
        s.photosPerSpread = min(max(s.photosPerSpread, 1), Spread.maxPhotos)
        return s
    }
}

/// A layout the user saved from a spread. Frames are stored relative to the spread (0...1),
/// so a template works for any album size.
struct UserTemplate: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var frames: [CGRect]
    var photoCount: Int { frames.count }

    func frames(for spread: CGSize) -> [CGRect] {
        frames.map { CGRect(x: $0.minX * spread.width, y: $0.minY * spread.height,
                            width: $0.width * spread.width, height: $0.height * spread.height) }
    }
}

enum TemplateLibrary {
    static var url: URL { PresetLibrary.url.deletingLastPathComponent().appendingPathComponent("templates.json") }

    static func load() -> [UserTemplate] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([UserTemplate].self, from: data)) ?? []
    }

    static func save(_ templates: [UserTemplate]) {
        if let data = try? JSONEncoder().encode(templates) { try? data.write(to: url, options: .atomic) }
    }
}

/// A named set of album specifications the user saved (for example their lab's specs).
struct SpecPreset: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var settings: AlbumSettings
}

/// Folder name under Application Support. Debug builds use their own, so testing never
/// touches the albums of the installed app.
enum AppDataFolder {
    static var name: String {
        Bundle.main.bundleIdentifier?.hasSuffix(".debug") == true ? "Spreadbook Debug" : "Spreadbook"
    }
}

enum PresetLibrary {
    static var url: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(AppDataFolder.name, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("presets.json")
    }

    static func load() -> [SpecPreset] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([SpecPreset].self, from: data)) ?? []
    }

    static func save(_ presets: [SpecPreset]) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(presets) { try? data.write(to: url, options: .atomic) }
    }
}

enum AlbumFormat: String, CaseIterable, Identifiable {
    case square, landscape, portrait
    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    /// Common finished page sizes in centimeters (width × height).
    var sizesCM: [(Double, Double)] {
        switch self {
        case .square: return [(20, 20), (25, 25), (30, 30), (35, 35), (40, 40)]
        case .landscape: return [(25, 20), (30, 20), (30, 25), (35, 25), (40, 30)]
        case .portrait: return [(20, 25), (20, 30), (25, 30), (25, 35), (30, 40)]
        }
    }
}

struct AlbumProject: Codable {
    var settings = AlbumSettings()
    var photos: [Photo] = []
    var spreads: [Spread] = []
    /// One bin per imported folder, in the order they were added.
    var bins: [PhotoBin] = []
}

extension AlbumProject {
    private enum CodingKeys: String, CodingKey { case settings, photos, spreads, bins }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        settings = try c.decodeIfPresent(AlbumSettings.self, forKey: .settings) ?? AlbumSettings()
        photos = try c.decodeIfPresent([Photo].self, forKey: .photos) ?? []
        spreads = try c.decodeIfPresent([Spread].self, forKey: .spreads) ?? []
        bins = try c.decodeIfPresent([PhotoBin].self, forKey: .bins) ?? []
    }
}

/// A group of photos in the library, made from one imported folder.
struct PhotoBin: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    /// The folder the photos came from.
    var path: String
}

enum PlacementGeometry {
    /// How much a rotated photo must be enlarged so it still covers its whole frame.
    static func coverScale(frame: CGSize, image: CGSize, angleDegrees: Double) -> CGFloat {
        guard angleDegrees != 0, image.width > 0, image.height > 0 else { return 1 }
        let t = abs(angleDegrees) * .pi / 180
        let c = CGFloat(abs(cos(t))), s = CGFloat(abs(sin(t)))
        let needW = frame.width * c + frame.height * s
        let needH = frame.width * s + frame.height * c
        return max(1, needW / image.width, needH / image.height)
    }

    /// Where the photo sits inside its frame (frame-local coordinates, y down), filling the frame.
    static func imageRect(frame: CGSize, imageAspect: Double, focusX: Double, focusY: Double, zoom: Double) -> CGRect {
        guard frame.width > 0, frame.height > 0, imageAspect > 0 else { return CGRect(origin: .zero, size: frame) }
        var w = frame.width
        var h = w / imageAspect
        if h < frame.height { h = frame.height; w = h * imageAspect }
        let z = max(zoom, 1)
        w *= z; h *= z
        return CGRect(x: -(w - frame.width) * focusX, y: -(h - frame.height) * focusY, width: w, height: h)
    }
}

enum EditorTool: String {
    case select, hand
}

/// Choices in the Export window. The folder, format and quality are remembered for next time.
struct ExportOptions {
    var folder: URL?
    var format: ExportFormat = .jpeg
    var jpegQuality: Double = 0.95
    var allSpreads = true
    var range = ""
    var singlePages = false

    static func fromDefaults() -> ExportOptions {
        let d = UserDefaults.standard
        var o = ExportOptions()
        if let path = d.string(forKey: "export.folder") { o.folder = URL(fileURLWithPath: path, isDirectory: true) }
        if let f = d.string(forKey: "export.format").flatMap(ExportFormat.init(rawValue:)) { o.format = f }
        if d.object(forKey: "export.quality") != nil { o.jpegQuality = d.double(forKey: "export.quality") }
        o.singlePages = d.bool(forKey: "export.singlePages")
        return o
    }

    func saveAsDefaults() {
        let d = UserDefaults.standard
        d.set(folder?.path, forKey: "export.folder")
        d.set(format.rawValue, forKey: "export.format")
        d.set(jpegQuality, forKey: "export.quality")
        d.set(singlePages, forKey: "export.singlePages")
    }
}
