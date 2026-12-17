import Foundation
import Testing
import UIKit
@testable import PlantDoctor

struct ClassifierTests {
    let labels: [String]
    let classifier: MockPlantClassifier

    init() throws {
        labels = try BundledDiseaseRepository().labels
        classifier = MockPlantClassifier(labels: labels, delay: .zero)
    }

    static func sample(_ index: Int) throws -> UIImage {
        let url = try #require(Bundle.main.url(forResource: "sample_leaf_\(index)", withExtension: "jpg"))
        return try #require(ImageResizer.downsample(Data(contentsOf: url)))
    }

    @Test(arguments: 1...6)
    func returnsSortedTop3(index: Int) async throws {
        let predictions = try await classifier.classify(Self.sample(index), topK: 3)
        #expect(predictions.count == 3)
        #expect(Set(predictions.map(\.rawLabel)).count == 3)
        #expect(predictions.map(\.confidence) == predictions.map(\.confidence).sorted(by: >))
        #expect(predictions.map(\.confidence).reduce(0, +) <= 1)
        #expect(predictions.allSatisfy { labels.contains($0.rawLabel) })
    }

    @Test func samePhotoGivesSameAnswer() async throws {
        let first = try await classifier.classify(Self.sample(2), topK: 3)
        let second = try await classifier.classify(Self.sample(2), topK: 3)
        #expect(first == second)
    }

    @Test func missingModelFileFailsWithAFriendlyError() async throws {
        let broken = CoreMLPlantClassifier(modelURL: URL(fileURLWithPath: "/missing.mlmodelc"))
        await #expect(throws: PlantDoctorError.modelUnavailable) {
            try await broken.classify(Self.sample(1), topK: 3)
        }
    }
}

struct ImageResizerTests {
    @Test func shrinksToTheLongSideAndKeepsTheShape() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let large = UIGraphicsImageRenderer(size: CGSize(width: 3000, height: 1500), format: format).image { context in
            UIColor.green.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 3000, height: 1500))
        }
        let data = try #require(large.jpegData(compressionQuality: 1))
        let small = try #require(ImageResizer.downsample(data)?.cgImage)
        #expect(small.width == 1024)
        #expect(small.height == 512)
    }

    @Test func rejectsDataThatIsNotAnImage() {
        #expect(ImageResizer.downsample(Data("not an image".utf8)) == nil)
    }
}
