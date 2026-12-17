import UIKit

/// Stands in until the trained model exists. The same photo always gets the same made-up answer.
struct MockPlantClassifier: PlantClassifier {
    /// Saved with each scan, so old demo results stay marked after the real model arrives.
    static let version = "demo"

    let isDemo = true
    let labels: [String]
    /// A short pause, so the progress state is visible during development.
    var delay: Duration = .milliseconds(350)

    func modelInfo() async throws -> ModelInfo {
        ModelInfo(name: "Demo", version: Self.version)
    }

    func classify(_ image: UIImage, topK: Int) async throws -> [Prediction] {
        guard let hash = Self.hash(of: image) else { throw PlantDoctorError.imageUnreadable }
        guard !labels.isEmpty else { throw PlantDoctorError.modelUnavailable }
        try await Task.sleep(for: delay)

        // Top confidence falls between 0.42 and 0.97, so some photos also trigger the "Not sure" state.
        let top = 0.42 + Double((hash >> 8) % 56) / 100
        let shares = [top, (1 - top) * 0.6, (1 - top) * 0.25]
        let first = Int(hash % UInt64(labels.count))

        return shares.prefix(min(topK, labels.count)).enumerated().map { index, confidence in
            // 7 and 38 share no factor, so the three labels always differ.
            Prediction(rawLabel: labels[(first + index * 7) % labels.count], confidence: confidence)
        }
    }

    /// FNV-1a hash of a 16 x 16 grayscale copy of the image.
    private static func hash(of image: UIImage) -> UInt64? {
        guard let cgImage = image.cgImage else { return nil }
        let side = 16
        var pixels = [UInt8](repeating: 0, count: side * side)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue
            ) else { return false }
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard drawn else { return nil }
        return pixels.reduce(14_695_981_039_346_656_037) { ($0 ^ UInt64($1)) &* 1_099_511_628_211 }
    }
}
