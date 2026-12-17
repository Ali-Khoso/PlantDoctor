import Foundation

/// One class the model considered, with how sure it was.
struct Prediction: Identifiable, Hashable, Sendable {
    let rawLabel: String
    let plant: String
    let condition: String
    let isHealthy: Bool
    /// 0...1
    let confidence: Double

    /// A label appears at most once per scan, so it doubles as a stable identity for SwiftUI.
    var id: String { rawLabel }

    init(rawLabel: String, confidence: Double) {
        let parsed = ClassLabelParser.parse(rawLabel)
        self.rawLabel = rawLabel
        self.plant = parsed.plant
        self.condition = parsed.condition
        self.isHealthy = parsed.isHealthy
        self.confidence = min(max(confidence, 0), 1)
    }
}

/// What the app is willing to claim about a scan.
enum ScanStatus: Equatable, Sendable {
    case healthy, diseased, unsure

    /// Below this confidence we never name a disease as the answer.
    static let minimumConfidence = 0.60

    init(top: Prediction?) {
        guard let top, top.confidence >= Self.minimumConfidence else { self = .unsure; return }
        self = top.isHealthy ? .healthy : .diseased
    }
}
