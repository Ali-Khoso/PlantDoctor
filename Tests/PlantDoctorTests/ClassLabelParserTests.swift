import Testing
@testable import PlantDoctor

struct ClassLabelParserTests {
    @Test(arguments: [
        ("Tomato___Early_blight", "Tomato", "Early blight", false),
        ("Tomato___healthy", "Tomato", "healthy", true),
        ("Corn_(maize)___Common_rust_", "Corn (maize)", "Common rust", false),
        ("Pepper,_bell___Bacterial_spot", "Pepper, bell", "Bacterial spot", false),
        ("Corn_(maize)___Cercospora_leaf_spot Gray_leaf_spot", "Corn (maize)", "Cercospora leaf spot Gray leaf spot", false),
        ("Unknown", "Unknown", "", false),
        ("", "", "", false),
    ])
    func parsesLabel(raw: String, plant: String, condition: String, isHealthy: Bool) {
        let parsed = ClassLabelParser.parse(raw)
        #expect(parsed == .init(plant: plant, condition: condition, isHealthy: isHealthy))
    }

    @Test(arguments: [(0.59, ScanStatus.unsure), (0.60, .diseased), (0.99, .diseased)])
    func lowConfidenceIsNeverADiagnosis(confidence: Double, expected: ScanStatus) {
        #expect(ScanStatus(top: Prediction(rawLabel: "Tomato___Late_blight", confidence: confidence)) == expected)
    }

    @Test func healthyAndMissingPredictions() {
        #expect(ScanStatus(top: Prediction(rawLabel: "Apple___healthy", confidence: 0.9)) == .healthy)
        #expect(ScanStatus(top: nil) == .unsure)
    }
}
