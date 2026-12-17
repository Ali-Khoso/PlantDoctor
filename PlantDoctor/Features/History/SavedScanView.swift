import SwiftUI

/// Loads a saved scan and shows it on the normal result screen.
struct SavedScanView: View {
    let id: UUID

    /// A copy of the values, so this screen stays valid if the record is deleted from another tab.
    @State private var result: ScanResult?
    @State private var isMissing = false
    @Environment(AppDependencies.self) private var dependencies

    var body: some View {
        Group {
            if let result {
                ResultView(result: result)
            } else if isMissing {
                ContentUnavailableView("This scan is no longer available", systemImage: "leaf")
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .appBackground()
        .task {
            guard result == nil else { return }
            guard let record = dependencies.store?.record(id: id) else { isMissing = true; return }
            let predictions = record.predictions, date = record.date, version = record.modelVersion
            guard let image = await ImageResizer.downsampleInBackground(record.imageData) else { isMissing = true; return }
            result = ScanResult(
                id: id, image: image, predictions: predictions, date: date,
                modelVersion: version, isDemo: version == MockPlantClassifier.version
            )
        }
    }
}
