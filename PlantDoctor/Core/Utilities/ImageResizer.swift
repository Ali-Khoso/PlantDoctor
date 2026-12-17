import ImageIO
import UIKit

/// Shrinks photos with ImageIO, which never decodes the full-size picture into memory.
enum ImageResizer {
    /// Long side used for analysis and for storage.
    static let maxPixelSize = 1024

    /// Also bakes in the EXIF rotation, so the result is always upright.
    static func downsample(_ data: Data, maxPixelSize: Int = maxPixelSize) -> UIImage? {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions) else { return nil }
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ] as [CFString: Any] as CFDictionary
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options).map { UIImage(cgImage: $0) }
    }

    static func jpegData(from image: UIImage) -> Data? {
        image.jpegData(compressionQuality: 0.8)
    }

    /// Runs `downsample` on a background thread.
    static func downsampleInBackground(_ data: Data, maxPixelSize: Int = maxPixelSize) async -> UIImage? {
        await Task.detached(priority: .userInitiated) { downsample(data, maxPixelSize: maxPixelSize) }.value
    }
}
