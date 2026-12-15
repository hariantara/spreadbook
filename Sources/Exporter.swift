import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

/// Renders spreads at full print resolution (sRGB JPEG, with bleed).
enum Exporter {
    static func pixelSize(_ s: AlbumSettings) -> (Int, Int) {
        let w = (Double(s.spreadSize.width) + 2 * s.bleed) * s.dpi
        let h = (Double(s.spreadSize.height) + 2 * s.bleed) * s.dpi
        return (Int(w.rounded()), Int(h.rounded()))
    }

    static func render(_ spread: Spread, frames: [CGRect], photos: [UUID: Photo], settings s: AlbumSettings) -> CGImage? {
        let (pxW, pxH) = pixelSize(s)
        guard pxW > 0, pxH > 0,
              let cs = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: pxW, height: pxH, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: cs, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.interpolationQuality = .high
        ctx.setFillColor(s.background.cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: pxW, height: pxH))

        let dpi = CGFloat(s.dpi), bleed = CGFloat(s.bleed)
        let spreadSize = s.spreadSize
        let eps: CGFloat = 0.001
        let canvasH = CGFloat(pxH)

        for (placement, frame) in zip(spread.placements, frames) {
            guard let photo = photos[placement.photoID] else { continue }
            // Frames touching the trim edge are extended into the bleed area.
            var f = frame.offsetBy(dx: bleed, dy: bleed)
            if frame.minX <= eps { f.origin.x -= bleed; f.size.width += bleed }
            if frame.minY <= eps { f.origin.y -= bleed; f.size.height += bleed }
            if frame.maxX >= spreadSize.width - eps { f.size.width += bleed }
            if frame.maxY >= spreadSize.height - eps { f.size.height += bleed }

            let fpx = CGRect(x: f.minX * dpi, y: f.minY * dpi, width: f.width * dpi, height: f.height * dpi)
            let ir = PlacementGeometry.imageRect(frame: fpx.size, imageAspect: photo.aspect,
                                                 focusX: placement.focusX, focusY: placement.focusY,
                                                 zoom: placement.zoom).offsetBy(dx: fpx.minX, dy: fpx.minY)
            let need = Int(max(ir.width, ir.height).rounded(.up))
            guard let img = ImageIOHelper.thumbnail(url: photo.url, maxPixel: need, fullQuality: true) else { continue }

            // Core Graphics has its origin at the bottom-left.
            let frameCG = CGRect(x: fpx.minX, y: canvasH - fpx.maxY, width: fpx.width, height: fpx.height)
            let imgCG = CGRect(x: ir.minX, y: canvasH - ir.maxY, width: ir.width, height: ir.height)
            ctx.saveGState()
            ctx.clip(to: frameCG)
            ctx.draw(img, in: imgCG)
            ctx.restoreGState()
        }
        return ctx.makeImage()
    }

    static func exportSpread(_ spread: Spread, frames: [CGRect], photos: [UUID: Photo],
                             settings: AlbumSettings, to url: URL) -> Bool {
        guard let img = render(spread, frames: frames, photos: photos, settings: settings),
              let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil)
        else { return false }
        let props: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: 0.95,
            kCGImagePropertyDPIWidth: settings.dpi,
            kCGImagePropertyDPIHeight: settings.dpi,
        ]
        CGImageDestinationAddImage(dest, img, props as CFDictionary)
        return CGImageDestinationFinalize(dest)
    }
}
