import Observation
import OSLog
import UIKit

/// Drives the flow: pick or take a photo, preview it, analyze it, show the result.
@MainActor @Observable
final class ScanViewModel {
    var path: [AppRoute] = []
    var error: PlantDoctorError?
    private(set) var photo: UIImage?
    private(set) var isLoadingPhoto = false
    private(set) var isAnalyzing = false
    private(set) var savedIDs: Set<UUID> = []

    let classifier: any PlantClassifier
    private let store: (any ScanStore)?
    private let savesAutomatically: () -> Bool
    private let log = Logger(subsystem: "PlantDoctor", category: "Scan")

    init(
        classifier: any PlantClassifier,
        store: (any ScanStore)?,
        savesAutomatically: @escaping () -> Bool = { AppSettings.savesScans }
    ) {
        self.classifier = classifier
        self.store = store
        self.savesAutomatically = savesAutomatically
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
            if savesAutomatically() { await save(result) }
        } catch {
            self.error = error as? PlantDoctorError ?? .analysisFailed
        }
    }

    func save(_ result: ScanResult) async {
        guard let store, !savedIDs.contains(result.id) else { return }
        savedIDs.insert(result.id) // set first, so a double tap cannot save twice
        do {
            try await store.save(result)
        } catch {
            savedIDs.remove(result.id)
            self.error = .saveFailed
        }
    }

    func scanAgain() {
        path = []
        photo = nil
    }
}
