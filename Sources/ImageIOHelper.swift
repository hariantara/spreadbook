import Foundation
import ImageIO
import AppKit
import UniformTypeIdentifiers

enum ImageIOHelper {
    static let rawExtensions: Set<String> = ["dng", "cr2", "cr3", "nef", "nrw", "arw", "raf", "orf", "rw2", "pef", "srw"]
    static let supportedExtensions: Set<String> = rawExtensions.union(["jpg", "jpeg", "png", "heic", "heif", "tif", "tiff", "webp"])

    /// Decodes an image scaled so its longest side is at most `maxPixel`, with EXIF rotation applied.
    static func thumbnail(url: URL, maxPixel: Int, fullQuality: Bool = false) -> CGImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary) else { return nil }
        let isRaw = rawExtensions.contains(url.pathExtension.lowercased())
        // For RAW files the embedded preview is much faster to read than decoding the sensor data.
        let useEmbedded = isRaw && !fullQuality
        var opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: max(maxPixel, 16),
            kCGImageSourceShouldCacheImmediately: true,
        ]
        opts[useEmbedded ? kCGImageSourceCreateThumbnailFromImageIfAbsent : kCGImageSourceCreateThumbnailFromImageAlways] = true
        return CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary)
    }

    static func readPhoto(url: URL) -> Photo? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any],
              var w = props[kCGImagePropertyPixelWidth] as? Int,
              var h = props[kCGImagePropertyPixelHeight] as? Int,
              w > 0, h > 0 else { return nil }
        let orientation = props[kCGImagePropertyOrientation] as? Int ?? 1
        if orientation >= 5 { swap(&w, &h) }
        var date: Date?
        if let exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any],
           let s = exif[kCGImagePropertyExifDateTimeOriginal] as? String {
            date = exifDateFormatter.date(from: s)
        }
        if date == nil {
            date = (try? url.resourceValues(forKeys: [.creationDateKey]))?.creationDate
        }
        return Photo(path: url.standardizedFileURL.path, pixelWidth: w, pixelHeight: h, captureDate: date)
    }

    private static let exifDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy:MM:dd HH:mm:ss"
        return f
    }()

    /// Finds image files in the given files/folders (folders are searched recursively).
    static func scanPhotos(urls: [URL], skipping existing: Set<String>) -> [Photo] {
        let fm = FileManager.default
        var files: [URL] = []
        for url in urls {
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else { continue }
            if isDir.boolValue {
                guard let en = fm.enumerator(at: url, includingPropertiesForKeys: [.isRegularFileKey],
                                             options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { continue }
                for case let f as URL in en where supportedExtensions.contains(f.pathExtension.lowercased()) {
                    files.append(f)
                }
            } else if supportedExtensions.contains(url.pathExtension.lowercased()) {
                files.append(url)
            }
        }
        var seen = existing
        files = files.filter { seen.insert($0.standardizedFileURL.path).inserted }
        guard !files.isEmpty else { return [] }

        var results = [Photo?](repeating: nil, count: files.count)
        let lock = NSLock()
        DispatchQueue.concurrentPerform(iterations: files.count) { i in
            let p = readPhoto(url: files[i])
            lock.lock(); results[i] = p; lock.unlock()
        }
        return results.compactMap { $0 }
    }
}

final class ThumbnailLoader: @unchecked Sendable {
    static let shared = ThumbnailLoader()
    private let cache = NSCache<NSString, NSImage>()

    init() {
        cache.countLimit = 800
        cache.totalCostLimit = 1_200_000_000 // bytes of decoded images kept in memory
    }

    /// Rounds sizes up to a few buckets so views of similar size share cached images.
    static func bucket(_ pixels: CGFloat) -> Int {
        for b in [256, 512, 1024, 2048, 4096] where CGFloat(b) >= pixels { return b }
        return 4096
    }

    func cached(url: URL, maxPixel: Int) -> NSImage? {
        cache.object(forKey: "\(url.path)#\(maxPixel)" as NSString)
    }

    func image(url: URL, maxPixel: Int) async -> NSImage? {
        let key = "\(url.path)#\(maxPixel)" as NSString
        if let img = cache.object(forKey: key) { return img }
        let cg = await Task.detached(priority: .utility) {
            ImageIOHelper.thumbnail(url: url, maxPixel: maxPixel)
        }.value
        guard let cg else { return nil }
        let img = NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
        cache.setObject(img, forKey: key, cost: cg.width * cg.height * 4)
        return img
    }
}
