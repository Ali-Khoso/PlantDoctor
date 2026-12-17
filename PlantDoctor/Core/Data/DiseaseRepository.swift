import Foundation

protocol DiseaseRepository: Sendable {
    /// Every class the model can return, in the order the model was trained with.
    var labels: [String] { get }
    func info(for label: String) -> DiseaseInfo?
}

extension DiseaseRepository {
    /// Translated plant name, or the parsed label when the JSON has no entry for it.
    func plantName(for label: String, in language: AppLanguage) -> String {
        info(for: label)?.plantName[language] ?? ClassLabelParser.parse(label).plant
    }

    func conditionName(for label: String, in language: AppLanguage) -> String {
        info(for: label)?.displayName[language] ?? ClassLabelParser.parse(label).condition
    }

    /// Matches plant or condition in either language, so an Urdu user can also type "blight".
    func matches(_ label: String, query: String) -> Bool {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }
        return [AppLanguage.english, .urdu].contains { language in
            plantName(for: label, in: language).localizedStandardContains(query)
                || conditionName(for: label, in: language).localizedStandardContains(query)
        }
    }
}

/// Reads the bundled JSON once. Immutable afterwards, so it is safe to share between threads.
struct BundledDiseaseRepository: DiseaseRepository {
    let labels: [String]
    private let entries: [String: DiseaseInfo]

    init(bundle: Bundle = .main) throws {
        labels = try Self.decode([String].self, from: "labels", in: bundle)
        entries = try Self.decode([String: DiseaseInfo].self, from: "disease_info", in: bundle)
    }

    func info(for label: String) -> DiseaseInfo? { entries[label] }

    private static func decode<T: Decodable>(_ type: T.Type, from file: String, in bundle: Bundle) throws -> T {
        guard let url = bundle.url(forResource: file, withExtension: "json") else {
            throw PlantDoctorError.dataUnavailable
        }
        do {
            return try JSONDecoder().decode(type, from: Data(contentsOf: url))
        } catch {
            throw PlantDoctorError.dataUnavailable
        }
    }
}

/// Used only if the bundled files cannot be read. Names then come from the raw labels.
struct EmptyDiseaseRepository: DiseaseRepository {
    let labels: [String] = []
    func info(for label: String) -> DiseaseInfo? { nil }
}
