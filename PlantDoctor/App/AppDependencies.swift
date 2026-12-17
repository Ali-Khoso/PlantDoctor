import Observation
import SwiftData

/// Builds the services once and hands them to the views through the environment.
@MainActor @Observable
final class AppDependencies {
    let repository: any DiseaseRepository
    let classifier: any PlantClassifier
    let scan: ScanViewModel
    let store: (any ScanStore)?
    /// `nil` only if SwiftData cannot even open an in-memory store.
    let container: ModelContainer?
    /// A problem found while starting, shown once by `RootView`.
    var startupError: PlantDoctorError?

    init(inMemory: Bool = false) {
        do {
            repository = try BundledDiseaseRepository()
        } catch {
            repository = EmptyDiseaseRepository()
            startupError = .dataUnavailable
        }
        classifier = ClassifierFactory.make(labels: repository.labels)

        if let container = Self.makeContainer(inMemory: inMemory) {
            self.container = container
        } else {
            // Keep scanning usable even if the history file is damaged or the disk is full.
            container = Self.makeContainer(inMemory: true)
            startupError = .saveFailed
        }
        store = container.map { SwiftDataScanStore(context: $0.mainContext) }
        scan = ScanViewModel(classifier: classifier, store: store)
    }

    private static func makeContainer(inMemory: Bool) -> ModelContainer? {
        try? ModelContainer(for: ScanRecord.self, configurations: ModelConfiguration(isStoredInMemoryOnly: inMemory))
    }
}
