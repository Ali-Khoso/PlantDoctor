import Observation
import OSLog
import UIKit

/// Drives the flow: pick or take a photo, preview it, analyze it, show the result.
@MainActor @Observable
final class ScanViewModel {
    var path: [ScanRoute] = []
    var error: PlantDoctorError?
    private(set) var photo: UIImage?
    private(set) var isLoadingPhoto = false
    private(set) var isAnalyzing = false

    let classifier: any PlantClassifier
    private let log = Logger(subsystem: "PlantDoctor", category: "Scan")

    init(classifier: any PlantClassifier) {
        self.classifier = classifier
    }

    /// Shrinks the photo in the background, then opens the preview.
    func usePhoto(_ data: Data?) async {
        isLoadingPhoto = true
        defer { isLoadingPhoto = false }
        guard let data, let image = await ImageResizer.downsampleInBackground(data) else {
            error = .imageUnreadable
            return
        }
        photo = image
        path = [.preview]
    }

    func analyze() async {
        guard let photo, !isAnalyzing else { return }
        isAnalyzing = true
        defer { isAnalyzing = false }
        do {
            let start = ContinuousClock.now
            let predictions = try await classifier.classify(photo, topK: 3)
            log.debug("Inference took \(start.duration(to: .now).description, privacy: .public)")
            let version = try await classifier.modelInfo().version

            // The user may have gone back while the model was running.
            guard path.last == .preview else { return }
            let result = ScanResult(
                id: UUID(), image: photo, predictions: predictions, date: .now,
                modelVersion: version, isDemo: classifier.isDemo
            )
            path.append(.result(result))
            Haptics.result(result.status)
        } catch {
            self.error = error as? PlantDoctorError ?? .analysisFailed
        }
    }

    func scanAgain() {
        path = []
        photo = nil
    }
}
