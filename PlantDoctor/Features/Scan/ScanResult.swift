import UIKit

/// A finished scan, either fresh or reopened from history.
struct ScanResult: Identifiable, Hashable, Sendable {
    let id: UUID
    let image: UIImage
    let predictions: [Prediction]
    let date: Date
    let modelVersion: String
    let isDemo: Bool

    var top: Prediction? { predictions.first }
    var status: ScanStatus { ScanStatus(top: top) }

    static func == (lhs: ScanResult, rhs: ScanResult) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

enum ScanRoute: Hashable {
    case preview
    case result(ScanResult)
}
