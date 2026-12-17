import Observation

@MainActor @Observable
final class LibraryViewModel {
    struct PlantSection: Identifiable, Equatable {
        let plant: String
        let labels: [String]
        var id: String { plant }
    }

    var searchText = ""

    /// Conditions grouped by plant, in model order, with diseases before the healthy entry.
    func sections(in repository: any DiseaseRepository) -> [PlantSection] {
        var order: [String] = []
        var groups: [String: [String]] = [:]
        for label in repository.labels where repository.matches(label, query: searchText) {
            let plant = ClassLabelParser.parse(label).plant
            if groups[plant] == nil { order.append(plant) }
            groups[plant, default: []].append(label)
        }
        return order.map { plant in
            let labels = groups[plant] ?? []
            let healthy = labels.filter { ClassLabelParser.parse($0).isHealthy }
            return PlantSection(plant: plant, labels: labels.filter { !healthy.contains($0) } + healthy)
        }
    }
}
