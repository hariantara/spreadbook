import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import CoreImage

/// Renders spreads at full print resolution (JPEG in the album's color profile, trim included).
enum Exporter {
    static func pixelSize(_ s: AlbumSettings) -> (Int, Int) {
        (Int((s.outputWidth * s.dpi).rounded()), Int((s.outputHeight * s.dpi).rounded()))
    }

    /// Size of a single-page file (first or last page of an album that starts/ends with a single page).
    static func singlePagePixelSize(_ s: AlbumSettings) -> (Int, Int) {
        let w = (s.pageWidth + s.trimOuter + s.trimInside) * s.dpi
        return (Int(w.rounded()), Int((s.outputHeight * s.dpi).rounded()))
    }

    /// Renders the whole spread. When `side` is set, only that page is kept.
    static func render(_ spread: Spread, frames: [CGRect], photos: [UUID: Photo], settings s: AlbumSettings,
                       side: PageMode? = nil) -> CGImage? {
        guard let full = renderSpread(spread, frames: frames, photos: photos, settings: s) else { return nil }
        guard side == .left || side == .right else { return full }
        let dpi = s.dpi
        let pageW = (s.pageWidth + s.trimOuter + s.trimInside) * dpi
        let foldX = (s.trimOuter + s.pageWidth) * dpi
        let x = side == .left ? 0 : foldX - s.trimInside * dpi
        let crop = CGRect(x: x.rounded(), y: 0, width: pageW.rounded(), height: Double(full.height))
        return full.cropping(to: crop)
    }

    private static func renderSpread(_ spread: Spread, frames: [CGRect], photos: [UUID: Photo], settings s: AlbumSettings) -> CGImage? {
        let (pxW, pxH) = pixelSize(s)
        guard pxW > 0, pxH > 0,
              case let cs = s.colorProfile.colorSpace,
              let ctx = CGContext(data: nil, width: pxW, height: pxH, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: cs, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.interpolationQuality = .high
        ctx.setFillColor(s.background.cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: pxW, height: pxH))

        let dpi = CGFloat(s.dpi)
        let bleedX = CGFloat(s.trimOuter), bleedY = CGFloat(s.trimTopBottom)
        let spreadSize = s.spreadSize
        let eps: CGFloat = 0.001
        let canvasH = CGFloat(pxH)

        // The background photo first, covering the whole spread, then the framed photos on top.
        var items = Array(zip(spread.placements, frames))
        if let bg = spread.background { items.insert((bg, CGRect(origin: .zero, size: spreadSize)), at: 0) }
        for (placement, frame) in items {
            guard let photo = photos[placement.photoID] else { continue }
            // Frames touching the trim line are extended over the trim, so nothing white shows after cutting.
            var f = frame.offsetBy(dx: bleedX, dy: bleedY)
            if frame.minX <= eps { f.origin.x -= bleedX; f.size.width += bleedX }
            if frame.minY <= eps { f.origin.y -= bleedY; f.size.height += bleedY }
            if frame.maxX >= spreadSize.width - eps { f.size.width += bleedX }
            if frame.maxY >= spreadSize.height - eps { f.size.height += bleedY }

            let fpx = CGRect(x: f.minX * dpi, y: f.minY * dpi, width: f.width * dpi, height: f.height * dpi)
            let ir = PlacementGeometry.imageRect(frame: fpx.size, imageAspect: photo.aspect,
                                                 focusX: placement.focusX, focusY: placement.focusY,
                                                 zoom: placement.zoom).offsetBy(dx: fpx.minX, dy: fpx.minY)
            let k = PlacementGeometry.coverScale(frame: fpx.size, image: ir.size, angleDegrees: placement.angle)
            let need = Int((max(ir.width, ir.height) * k).rounded(.up))
            guard var img = ImageIOHelper.thumbnail(url: photo.url, maxPixel: need, fullQuality: true) else { continue }
            if placement.hasToneAdjustments, let toned = applyTone(img, placement) { img = toned }

            // Core Graphics has its origin at the bottom-left.
            let frameCG = CGRect(x: fpx.minX, y: canvasH - fpx.maxY, width: fpx.width, height: fpx.height)
            let imgCG = CGRect(x: ir.minX, y: canvasH - ir.maxY, width: ir.width, height: ir.height)
            let pointsToPixels = dpi / 72
            let radius = min(CGFloat(placement.cornerRadius) * pointsToPixels, min(frameCG.width, frameCG.height) / 2)
            let shape = CGPath(roundedRect: frameCG, cornerWidth: radius, cornerHeight: radius, transform: nil)

            ctx.saveGState()
            ctx.setAlpha(CGFloat(placement.opacity))
            ctx.addPath(shape)
            ctx.clip()
            if placement.angle != 0 || k != 1 {
                ctx.translateBy(x: frameCG.midX, y: frameCG.midY)
                ctx.rotate(by: -CGFloat(placement.angle) * .pi / 180) // clockwise on paper
                ctx.scaleBy(x: k, y: k)
                ctx.translateBy(x: -frameCG.midX, y: -frameCG.midY)
            }
            ctx.draw(img, in: imgCG)
            ctx.restoreGState()

            if placement.borderWidth > 0 {
                let bw = CGFloat(placement.borderWidth) * pointsToPixels
                let inset = frameCG.insetBy(dx: bw / 2, dy: bw / 2)
                let r = max(radius - bw / 2, 0)
                ctx.saveGState()
                ctx.setAlpha(CGFloat(placement.opacity))
                ctx.setStrokeColor(placement.borderColor.cgColor)
                ctx.setLineWidth(bw)
                ctx.addPath(CGPath(roundedRect: inset, cornerWidth: r, cornerHeight: r, transform: nil))
                ctx.strokePath()
                ctx.restoreGState()
            }
        }
        return ctx.makeImage()
    }

    private static let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    /// Brightness, contrast and saturation, matching what the editor shows.
    private static func applyTone(_ image: CGImage, _ p: Placement) -> CGImage? {
        let input = CIImage(cgImage: image)
        guard let filter = CIFilter(name: "CIColorControls") else { return nil }
        filter.setValue(input, forKey: kCIInputImageKey)
        filter.setValue(p.brightnessAmount, forKey: kCIInputBrightnessKey)
        filter.setValue(p.contrastAmount, forKey: kCIInputContrastKey)
        filter.setValue(p.saturationAmount, forKey: kCIInputSaturationKey)
        guard let output = filter.outputImage else { return nil }
        return ciContext.createCGImage(output, from: input.extent)
    }

    /// Writes one rendered image as JPEG, TIFF or PNG, tagged with the print resolution.
    static func write(_ img: CGImage, format: ExportFormat, quality: Double, dpi: Double, to url: URL) -> Bool {
        let type: UTType = format == .tiff ? .tiff : format == .png ? .png : .jpeg
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, type.identifier as CFString, 1, nil) else { return false }
        var props: [CFString: Any] = [
            kCGImagePropertyDPIWidth: dpi,
            kCGImagePropertyDPIHeight: dpi,
        ]
        switch format {
        case .jpeg: props[kCGImageDestinationLossyCompressionQuality] = quality
        case .tiff: props[kCGImagePropertyTIFFDictionary] = [kCGImagePropertyTIFFCompression: 5] // LZW
        default: break
        }
        CGImageDestinationAddImage(dest, img, props as CFDictionary)
        return CGImageDestinationFinalize(dest)
    }

    static func exportSpread(_ spread: Spread, frames: [CGRect], photos: [UUID: Photo],
                             settings: AlbumSettings, side: PageMode? = nil, to url: URL) -> Bool {
        guard let img = render(spread, frames: frames, photos: photos, settings: settings, side: side) else { return false }
        return write(img, format: .jpeg, quality: 0.95, dpi: settings.dpi, to: url)
    }
}

enum ExportFormat: String, CaseIterable, Identifiable, Codable {
    case jpeg, tiff, png, pdf
    var id: String { rawValue }
    var title: String {
        switch self {
        case .jpeg: "JPG"
        case .tiff: "TIFF"
        case .png: "PNG"
        case .pdf: "PDF (one file)"
        }
    }
    var fileExtension: String {
        switch self {
        case .jpeg: "jpg"
        case .tiff: "tif"
        case .png: "png"
        case .pdf: "pdf"
        }
    }
}

/// Collects rendered pages into one PDF. Each page is the size of the printed sheet (trim included).
/// Pages are stored JPEG-compressed, so the file stays a sensible size.
final class PDFAlbumWriter {
    private let context: CGContext
    private let dpi: Double
    private let quality: Double

    init?(url: URL, dpi: Double, quality: Double, title: String) {
        var box = CGRect(x: 0, y: 0, width: 612, height: 792)
        let info: [CFString: Any] = [kCGPDFContextTitle: title, kCGPDFContextCreator: "Spreadbook"]
        guard let ctx = CGContext(url as CFURL, mediaBox: &box, info as CFDictionary) else { return nil }
        context = ctx
        self.dpi = dpi
        self.quality = quality
    }

    func add(_ img: CGImage) -> Bool {
        // Re-encode as JPEG so Quartz embeds the compressed data rather than raw pixels.
        let data = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else { return false }
        CGImageDestinationAddImage(dest, img, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        guard CGImageDestinationFinalize(dest),
              let src = CGImageSourceCreateWithData(data, nil),
              let jpeg = CGImageSourceCreateImageAtIndex(src, 0, nil) else { return false }
        var box = CGRect(x: 0, y: 0, width: Double(img.width) / dpi * 72, height: Double(img.height) / dpi * 72)
        context.beginPage(mediaBox: &box)
        context.draw(jpeg, in: box)
        context.endPage()
        return true
    }

    func close() { context.closePDF() }
}

/// Parses a spread range such as "1, 2, 5-7" into zero-based indices. Returns nil when it can't be read.
enum SpreadRange {
    static func parse(_ text: String, count: Int) -> [Int]? {
        var result = Set<Int>()
        let parts = text.split(whereSeparator: { $0 == "," || $0 == ";" || $0 == " " }).map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard !parts.isEmpty else { return nil }
        for part in parts {
            let ends = part.split(separator: "-", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            if ends.count == 1, let n = Int(ends[0]) {
                guard (1...count).contains(n) else { return nil }
                result.insert(n - 1)
            } else if ends.count == 2, let a = Int(ends[0]), let b = Int(ends[1]), a <= b {
                guard a >= 1, b <= count else { return nil }
                for n in a...b { result.insert(n - 1) }
            } else {
                return nil
            }
        }
        return result.sorted()
    }
}
