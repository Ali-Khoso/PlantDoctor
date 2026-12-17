import Testing
@testable import PlantDoctor

struct DiseaseRepositoryTests {
    let repository: BundledDiseaseRepository

    init() throws { repository = try BundledDiseaseRepository() }

    @Test func hasAll38UniqueClasses() {
        #expect(repository.labels.count == 38)
        #expect(Set(repository.labels).count == 38)
    }

    @Test func everyClassIsCompleteInBothLanguages() throws {
        for label in repository.labels {
            let info = try #require(repository.info(for: label), "Missing entry for \(label)")
            let isHealthy = ClassLabelParser.parse(label).isHealthy
            #expect((info.severity == .none) == isHealthy, "Severity does not fit \(label)")

            for language in [AppLanguage.english, .urdu] {
                #expect(!info.plantName[language].isEmpty && !info.displayName[language].isEmpty && !info.overview[language].isEmpty, "\(label)")
                #expect(!info.symptoms[language].isEmpty && !info.prevention[language].isEmpty, "\(label)")
                // Healthy classes get care tips. Diseases get causes and a treatment.
                #expect(info.careTips[language].isEmpty != isHealthy, "\(label)")
                #expect(info.treatment[language].isEmpty == isHealthy, "\(label)")
                #expect(info.causes[language].isEmpty == isHealthy, "\(label)")
            }
            #expect(info.treatment.en.count == info.treatment.ur.count, "\(label)")
            #expect(info.symptoms.en.count == info.symptoms.ur.count, "\(label)")
        }
    }

    @Test func searchesInBothLanguages() {
        let label = "Tomato___Early_blight"
        #expect(repository.matches(label, query: "BLIGHT"))
        #expect(repository.matches(label, query: " tomato "))
        #expect(repository.matches(label, query: "ٹماٹر"))
        #expect(repository.matches(label, query: ""))
        #expect(!repository.matches(label, query: "grape"))
    }

    @Test func unknownLabelFallsBackToTheParser() {
        #expect(repository.plantName(for: "Mango___Leaf_gall", in: .urdu) == "Mango")
        #expect(repository.conditionName(for: "Mango___Leaf_gall", in: .english) == "Leaf gall")
    }
}
