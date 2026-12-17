import Foundation
import SwiftData

/// One saved scan. Only the raw label is stored, so names always follow the current language.
@Model
final class ScanRecord {
    var id: UUID = UUID()
    var date: Date = Date()
    /// Kept in a separate file by SwiftData, so listing scans stays cheap.
    @Attribute(.externalStorage) var imageData: Data = Data()
    var topLabel: String = ""
    var topConfidence: Double = 0
    /// The runner-up predictions, encoded as `[StoredPrediction]`.
    var alternativesJSON: Data = Data()
    var modelVersion: String = ""

    init(id: UUID = UUID(), date: Date, imageData: Data, predictions: [Prediction], modelVersion: String) {
        self.id = id
        self.date = date
        self.imageData = imageData
        self.topLabel = predictions.first?.rawLabel ?? ""
        self.topConfidence = predictions.first?.confidence ?? 0
        let alternatives = predictions.dropFirst().map(StoredPrediction.init)
        self.alternativesJSON = (try? JSONEncoder().encode(alternatives)) ?? Data()
        self.modelVersion = modelVersion
    }

    var topPrediction: Prediction { Prediction(rawLabel: topLabel, confidence: topConfidence) }

    /// Best match first, in the same order the classifier returned them.
    var predictions: [Prediction] {
        let alternatives = (try? JSONDecoder().decode([StoredPrediction].self, from: alternativesJSON)) ?? []
        return [topPrediction] + alternatives.map { Prediction(rawLabel: $0.label, confidence: $0.confidence) }
    }
}

/// The small part of a `Prediction` worth saving. The rest is derived from the label.
struct StoredPrediction: Codable, Sendable {
    let label: String
    let confidence: Double

    init(_ prediction: Prediction) {
        label = prediction.rawLabel
        confidence = prediction.confidence
    }
}
