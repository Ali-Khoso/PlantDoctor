import Foundation
import Observation

@MainActor @Observable
final class CameraViewModel: Identifiable {
    enum State: Equatable { case starting, ready, denied, restricted, unavailable }

    private(set) var state = State.starting
    private(set) var hasFlash = false
    private(set) var isCapturing = false
    var isFlashOn = false
    var error: PlantDoctorError?

    let service: any CameraService

    init(service: any CameraService = DeviceCameraService()) {
        self.service = service
    }

    func start() async {
        switch service.authorization {
        case .authorized: break
        case .notDetermined:
            guard await service.requestAccess() else { state = .denied; return }
        case .denied: state = .denied; return
        case .restricted: state = .restricted; return
        }
        do {
            hasFlash = try await service.start()
            state = .ready
        } catch {
            state = .unavailable
        }
    }

    func stop() { service.stop() }

    /// Returns `nil` after a failure, which is reported through `error`.
    func capture() async -> Data? {
        guard state == .ready, !isCapturing else { return nil }
        isCapturing = true
        defer { isCapturing = false }
        do {
            return try await service.capturePhoto(flash: isFlashOn && hasFlash)
        } catch {
            self.error = .captureFailed
            return nil
        }
    }
}
