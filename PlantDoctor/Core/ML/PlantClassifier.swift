import CoreML
import UIKit
import Vision

struct ModelInfo: Equatable, Sendable {
    let name: String
    let version: String
}

protocol PlantClassifier: Sendable {
    /// `true` for the mock, so the UI can say clearly that results are not real.
    var isDemo: Bool { get }
    func modelInfo() async throws -> ModelInfo
    /// Returns predictions sorted by confidence, descending.
    func classify(_ image: UIImage, topK: Int) async throws -> [Prediction]
}

/// Runs the trained model. An actor, so the work stays off the main thread and the model loads only once.
actor CoreMLPlantClassifier: PlantClassifier {
    nonisolated let isDemo = false

    private struct Loaded {
        let vision: VNCoreMLModel
        let info: ModelInfo
    }

    private let modelURL: URL
    private var loaded: Loaded?

    init(modelURL: URL) {
        self.modelURL = modelURL
    }

    func modelInfo() async throws -> ModelInfo {
        try loadIfNeeded().info
    }

    func classify(_ image: UIImage, topK: Int) async throws -> [Prediction] {
        guard let cgImage = image.cgImage else { throw PlantDoctorError.imageUnreadable }
        let model = try loadIfNeeded()

        // Vision reads the input size from the model and scales the photo to fit it.
        let request = VNCoreMLRequest(model: model.vision)
        request.imageCropAndScaleOption = .centerCrop

        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: CGImagePropertyOrientation(image.imageOrientation))
        do {
            try handler.perform([request])
        } catch {
            throw PlantDoctorError.analysisFailed
        }

        // Any other result type means the file is not an image classifier with class labels.
        guard let observations = request.results as? [VNClassificationObservation], !observations.isEmpty else {
            throw PlantDoctorError.analysisFailed
        }
        return observations
            .sorted { $0.confidence > $1.confidence }
            .prefix(topK)
            .map { Prediction(rawLabel: $0.identifier, confidence: Double($0.confidence)) }
    }

    private func loadIfNeeded() throws -> Loaded {
        if let loaded { return loaded }
        do {
            let configuration = MLModelConfiguration()
            configuration.computeUnits = .all
            let model = try MLModel(contentsOf: modelURL, configuration: configuration)
            let version = model.modelDescription.metadata[.versionString] as? String
            let result = Loaded(
                vision: try VNCoreMLModel(for: model),
                info: ModelInfo(
                    name: modelURL.deletingPathExtension().lastPathComponent,
                    version: version.flatMap { $0.isEmpty ? nil : $0 } ?? "1.0"
                )
            )
            loaded = result
            return result
        } catch {
            throw PlantDoctorError.modelUnavailable
        }
    }
}

extension CGImagePropertyOrientation {
    /// UIKit and Core Graphics number the same eight orientations differently.
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .upMirrored: self = .upMirrored
        case .down: self = .down
        case .downMirrored: self = .downMirrored
        case .left: self = .left
        case .leftMirrored: self = .leftMirrored
        case .right: self = .right
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
