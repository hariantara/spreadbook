// Draws the app icon (1024×1024 PNG). Usage: swift scripts/make-icon.swift <output.png>
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon.png"
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
            blue: CGFloat(hex & 0xff) / 255, alpha: a)
}

// Background squircle with gradient (macOS icon grid: 824pt body inside 1024 canvas)
let body = CGRect(x: 100, y: 100, width: 824, height: 824)
let bg = CGPath(roundedRect: body, cornerWidth: 185, cornerHeight: 185, transform: nil)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: color(0x000000, 0.35))
ctx.addPath(bg); ctx.setFillColor(color(0x1F3A4D)); ctx.fillPath()
ctx.restoreGState()
ctx.saveGState()
ctx.addPath(bg); ctx.clip()
let grad = CGGradient(colorsSpace: cs, colors: [color(0x2E5E73), color(0x16283A)] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: 924), end: CGPoint(x: 0, y: 100), options: [])
ctx.restoreGState()

// Open album spread
let spread = CGRect(x: 190, y: 330, width: 644, height: 360)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: color(0x000000, 0.45))
ctx.setFillColor(color(0xFBF8F2))
ctx.fill(spread)
ctx.restoreGState()

// Photos on the spread: left page one big photo, right page two stacked
let m: CGFloat = 26, g: CGFloat = 14
let pageW = spread.width / 2
let left = CGRect(x: spread.minX + m, y: spread.minY + m, width: pageW - 2 * m, height: spread.height - 2 * m)
let rightX = spread.midX + m
let rightW = pageW - 2 * m
let topH = (spread.height - 2 * m - g) * 0.55
let botH = spread.height - 2 * m - g - topH
let r1 = CGRect(x: rightX, y: spread.maxY - m - topH, width: rightW, height: topH)
let r2 = CGRect(x: rightX, y: spread.minY + m, width: rightW, height: botH)

func photo(_ r: CGRect, _ top: UInt32, _ bottom: UInt32) {
    ctx.saveGState()
    ctx.clip(to: r)
    let gr = CGGradient(colorsSpace: cs, colors: [color(top), color(bottom)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(gr, start: CGPoint(x: r.midX, y: r.maxY), end: CGPoint(x: r.midX, y: r.minY), options: [])
    ctx.restoreGState()
}
photo(left, 0xF2B880, 0xC8553D)   // sunset
photo(r1, 0x9AD1D4, 0x3C7A89)     // sea
photo(r2, 0xE9D8A6, 0x94A060)     // field
// sun in the left photo
ctx.setFillColor(color(0xFFF1C9, 0.9))
ctx.fillEllipse(in: CGRect(x: left.midX - 40, y: left.midY - 10, width: 80, height: 80))

// Fold shading
let fold = CGGradient(colorsSpace: cs, colors: [color(0x000000, 0), color(0x000000, 0.18), color(0x000000, 0)] as CFArray,
                      locations: [0, 0.5, 1])!
ctx.saveGState()
ctx.clip(to: CGRect(x: spread.midX - 18, y: spread.minY, width: 36, height: spread.height))
ctx.drawLinearGradient(fold, start: CGPoint(x: spread.midX - 18, y: 0), end: CGPoint(x: spread.midX + 18, y: 0), options: [])
ctx.restoreGState()

let image = ctx.makeImage()!
let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: out) as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, image, nil)
CGImageDestinationFinalize(dest)
print("Wrote \(out)")
