import Foundation
import Testing
@testable import PlantDoctor

/// Compares the real model with the Python project's answers. Skipped until both files below exist:
/// - `PlantDiseaseClassifier.mlpackage`
/// - `SampleImages/expected.json`, for example `{ "reference_01.jpg": "Tomato___Early_blight" }`
struct ReferenceImageTests {
    private static let classifier = ClassifierFactory.make(labels: [])
    private static let expected: [String: String] = {
        guard let url = Bundle.main.url(forResource: "expected", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
    }()

    @Test(.enabled(if: !classifier.isDemo && !expected.isEmpty, "Waiting for the trained model and expected.json"))
    func topPredictionMatchesThePythonProject() async throws {
        let labels = Set(try BundledDiseaseRepository().labels)
        for (file, label) in Self.expected.sorted(by: { $0.key < $1.key }) {
            let url = try #require(Bundle.main.url(forResource: file, withExtension: nil), "Missing image \(file)")
            let image = try #require(ImageResizer.downsample(Data(contentsOf: url)))
            let predictions = try await Self.classifier.classify(image, topK: 3)
            #expect(predictions.first?.rawLabel == label, "\(file)")
            #expect(predictions.allSatisfy { labels.contains($0.rawLabel) }, "labels.json does not match the model")
        }

        // The first call loads the model, so time a later one against the 1 second promise.
        let first = try #require(Self.expected.keys.first.flatMap { Bundle.main.url(forResource: $0, withExtension: nil) })
        let image = try #require(ImageResizer.downsample(Data(contentsOf: first)))
        let duration = try await ContinuousClock().measure { _ = try await Self.classifier.classify(image, topK: 3) }
        #expect(duration < .seconds(1))
    }
}
