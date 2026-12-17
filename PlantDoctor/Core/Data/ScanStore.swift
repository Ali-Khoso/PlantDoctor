import Foundation
import SwiftData

@MainActor
protocol ScanStore {
    func record(id: UUID) -> ScanRecord?
    func save(_ result: ScanResult) async throws
    func delete(_ records: [ScanRecord]) throws
    func deleteAll() throws
}

@MainActor
struct SwiftDataScanStore: ScanStore {
    let context: ModelContext

    func record(id: UUID) -> ScanRecord? {
        var descriptor = FetchDescriptor(predicate: #Predicate<ScanRecord> { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    func save(_ result: ScanResult) async throws {
        // JPEG encoding takes a moment, so keep it off the main thread.
        let image = result.image
        guard let data = await Task.detached(operation: { ImageResizer.jpegData(from: image) }).value else {
            throw PlantDoctorError.saveFailed
        }
        context.insert(ScanRecord(
            id: result.id, date: result.date, imageData: data,
            predictions: result.predictions, modelVersion: result.modelVersion
        ))
        try commit()
    }

    func delete(_ records: [ScanRecord]) throws {
        records.forEach(context.delete)
        try commit()
    }

    func deleteAll() throws {
        do {
            try delete(context.fetch(FetchDescriptor<ScanRecord>()))
        } catch {
            throw PlantDoctorError.saveFailed
        }
    }

    private func commit() throws {
        do {
            try context.save()
        } catch {
            context.rollback() // keep the list in step with what is really on disk
            throw PlantDoctorError.saveFailed
        }
    }
}
