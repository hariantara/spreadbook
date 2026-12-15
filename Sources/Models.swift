import Foundation
import CoreGraphics

struct Photo: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var path: String
    var pixelWidth: Int
    var pixelHeight: Int
    var captureDate: Date?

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

/// A photo placed on a spread. Focus (0...1) chooses which part of the photo stays visible when cropped.
struct Placement: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var photoID: UUID
    var focusX: Double = 0.5
    var focusY: Double = 0.5
    var zoom: Double = 1.0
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

    init(id: UUID = UUID(), placements: [Placement] = [], variant: Int = 0,
         pageMode: PageMode = .auto, customFrames: [CGRect]? = nil) {
        self.id = id
        self.placements = placements
        self.variant = variant
        self.pageMode = pageMode
        self.customFrames = customFrames
    }

    private enum CodingKeys: String, CodingKey { case id, placements, variant, pageMode, customFrames }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        placements = try c.decodeIfPresent([Placement].self, forKey: .placements) ?? []
        variant = try c.decodeIfPresent(Int.self, forKey: .variant) ?? 0
        pageMode = try c.decodeIfPresent(PageMode.self, forKey: .pageMode) ?? .auto
        customFrames = try c.decodeIfPresent([CGRect].self, forKey: .customFrames)
    }
}

struct RGBColor: Codable, Hashable {
    var r: Double, g: Double, b: Double
    static let white = RGBColor(r: 1, g: 1, b: 1)
    var cgColor: CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: 1) }
}

/// All sizes are in inches.
struct AlbumSettings: Codable, Hashable {
    var pageWidth: Double = 12
    var pageHeight: Double = 12
    var dpi: Double = 300
    var margin: Double = 0.5
    var gap: Double = 0.15
    var bleed: Double = 0.125
    var avoidGutter: Bool = true
    var photosPerSpread: Int = 3
    var background: RGBColor = .white

    var spreadSize: CGSize { CGSize(width: pageWidth * 2, height: pageHeight) }

    func sanitized() -> AlbumSettings {
        var s = self
        s.pageWidth = min(max(s.pageWidth, 2), 40)
        s.pageHeight = min(max(s.pageHeight, 2), 40)
        s.dpi = min(max(s.dpi, 72), 1200)
        s.margin = min(max(s.margin, 0), min(s.pageWidth, s.pageHeight) / 4)
        s.gap = min(max(s.gap, 0), 2)
        s.bleed = min(max(s.bleed, 0), 1)
        s.photosPerSpread = min(max(s.photosPerSpread, 1), Spread.maxPhotos)
        return s
    }
}

struct AlbumProject: Codable {
    var settings = AlbumSettings()
    var photos: [Photo] = []
    var spreads: [Spread] = []
}

struct PageSizePreset: Identifiable {
    let name: String
    let width: Double
    let height: Double
    var id: String { name }

    static let all: [PageSizePreset] = [
        .init(name: "8 × 8 in square", width: 8, height: 8),
        .init(name: "10 × 10 in square", width: 10, height: 10),
        .init(name: "12 × 12 in square", width: 12, height: 12),
        .init(name: "10 × 8 in landscape", width: 10, height: 8),
        .init(name: "11 × 8.5 in landscape", width: 11, height: 8.5),
        .init(name: "14 × 11 in landscape", width: 14, height: 11),
        .init(name: "8 × 10 in portrait", width: 8, height: 10),
        .init(name: "30 × 30 cm square", width: 11.811, height: 11.811),
    ]
}

enum PlacementGeometry {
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
