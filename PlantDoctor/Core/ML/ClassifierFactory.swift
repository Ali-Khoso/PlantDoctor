import Foundation

/// The only place that decides between the real model and the mock.
enum ClassifierFactory {
    static let modelName = "PlantDiseaseClassifier"

    /// Xcode compiles `PlantDiseaseClassifier.mlpackage` to `.mlmodelc`. Adding the file is all it takes to switch.
    static func make(labels: [String], bundle: Bundle = .main) -> any PlantClassifier {
        if let url = bundle.url(forResource: modelName, withExtension: "mlmodelc") {
            CoreMLPlantClassifier(modelURL: url)
        } else {
            MockPlantClassifier(labels: labels)
        }
    }
}
