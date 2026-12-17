import SwiftUI

/// Every screen that can be pushed, in any tab.
enum AppRoute: Hashable {
    case preview
    case result(ScanResult)
    case savedScan(UUID)
    case details(label: String)
}

struct AppRouteView: View {
    let route: AppRoute
    @Environment(AppDependencies.self) private var dependencies

    var body: some View {
        switch route {
        case .preview: PhotoPreviewView(model: dependencies.scan)
        case .result(let result): ResultView(result: result, scan: dependencies.scan)
        case .savedScan(let id): SavedScanView(id: id)
        case .details(let label): DiseaseDetailView(label: label)
        }
    }
}
