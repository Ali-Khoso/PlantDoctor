import Foundation
import SwiftData
import Testing
import UIKit
@testable import PlantDoctor

@MainActor
struct HistoryTests {
    private let container: ModelContainer
    private let store: SwiftDataScanStore

    init() throws {
        container = try ModelContainer(for: ScanRecord.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        store = SwiftDataScanStore(context: container.mainContext)
    }

    private func makeResult(_ label: String = "Tomato___Early_blight", date: Date = .now) throws -> ScanResult {
        ScanResult(
            id: UUID(), image: try ClassifierTests.sample(1),
            predictions: [
                Prediction(rawLabel: label, confidence: 0.8),
                Prediction(rawLabel: "Apple___healthy", confidence: 0.1),
                Prediction(rawLabel: "Grape___Black_rot", confidence: 0.05),
            ],
            date: date, modelVersion: "1.2", isDemo: false
        )
    }

    private func records() throws -> [ScanRecord] {
        try container.mainContext.fetch(FetchDescriptor<ScanRecord>())
    }

    @Test func savedScanKeepsItsPredictionsAndASmallImage() async throws {
        let result = try makeResult()
        try await store.save(result)
        let record = try #require(store.record(id: result.id))
        #expect(store.record(id: UUID()) == nil)
        #expect(record.predictions == result.predictions)
        #expect(record.modelVersion == "1.2")
        let image = try #require(UIImage(data: record.imageData)?.cgImage)
        #expect(max(image.width, image.height) <= 1024)
    }

    @Test func deleteAndClearAll() async throws {
        for label in ["Apple___healthy", "Grape___Black_rot", "Peach___healthy"] { try await store.save(makeResult(label)) }
        let model = HistoryViewModel()
        model.delete(try records().filter { $0.topLabel == "Grape___Black_rot" }, from: store)
        #expect(try records().count == 2)
        model.clearAll(in: store)
        #expect(try records().isEmpty)
        #expect(model.error == nil)
    }

    @Test func searchMatchesPlantAndDisease() async throws {
        try await store.save(makeResult("Tomato___Late_blight"))
        try await store.save(makeResult("Grape___Black_rot"))
        let model = HistoryViewModel(), repository = try BundledDiseaseRepository()
        model.searchText = "late"
        #expect(model.filter(try records(), using: repository).map(\.topLabel) == ["Tomato___Late_blight"])
        model.searchText = "انگور"
        #expect(model.filter(try records(), using: repository).map(\.topLabel) == ["Grape___Black_rot"])
    }

    @Test func scansPersistAfterReopeningTheStore() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).store")
        let result = try makeResult()
        do {
            let first = try ModelContainer(for: ScanRecord.self, configurations: ModelConfiguration(url: url))
            try await SwiftDataScanStore(context: first.mainContext).save(result)
        }
        let second = try ModelContainer(for: ScanRecord.self, configurations: ModelConfiguration(url: url))
        let reopened = try second.mainContext.fetch(FetchDescriptor<ScanRecord>())
        #expect(reopened.map(\.id) == [result.id])
        #expect(reopened.first?.imageData.isEmpty == false)
    }

    @Test(arguments: [true, false])
    func autoSaveFollowsTheSetting(isOn: Bool) async throws {
        let classifier = MockPlantClassifier(labels: try BundledDiseaseRepository().labels, delay: .zero)
        let model = ScanViewModel(classifier: classifier, store: store, savesAutomatically: { isOn })
        await model.usePhoto(SampleLeavesRow.data("sample_leaf_3"))
        await model.analyze()
        #expect(try records().count == (isOn ? 1 : 0))

        // Saving by hand works when the setting is off, and never creates a duplicate.
        guard case .result(let result) = model.path.last else { Issue.record("No result shown"); return }
        await model.save(result)
        await model.save(result)
        #expect(try records().count == 1)
    }
}

@MainActor
struct LibraryViewModelTests {
    @Test func groupsEveryClassByPlant() throws {
        let repository = try BundledDiseaseRepository(), model = LibraryViewModel()
        let sections = model.sections(in: repository)
        #expect(sections.count == 14)
        #expect(sections.flatMap(\.labels).count == 38)
        #expect(sections.last?.labels.last == "Tomato___healthy")

        model.searchText = "mildew"
        #expect(model.sections(in: repository).flatMap(\.labels) == ["Cherry_(including_sour)___Powdery_mildew", "Squash___Powdery_mildew"])
        model.searchText = "zzz"
        #expect(model.sections(in: repository).isEmpty)
    }
}
