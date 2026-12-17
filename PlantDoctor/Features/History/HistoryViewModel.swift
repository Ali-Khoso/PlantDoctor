import Observation

@MainActor @Observable
final class HistoryViewModel {
    var searchText = ""
    var error: PlantDoctorError?

    func filter(_ records: [ScanRecord], using repository: any DiseaseRepository) -> [ScanRecord] {
        records.filter { repository.matches($0.topLabel, query: searchText) }
    }

    func delete(_ records: [ScanRecord], from store: (any ScanStore)?) {
        perform { try store?.delete(records) }
    }

    func clearAll(in store: (any ScanStore)?) {
        perform { try store?.deleteAll() }
    }

    private func perform(_ action: () throws -> Void) {
        do { try action() } catch { self.error = .saveFailed }
    }
}
