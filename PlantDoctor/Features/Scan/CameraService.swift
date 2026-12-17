import AVFoundation

enum CameraAuthorization: Sendable { case notDetermined, authorized, denied, restricted }

/// Behind a protocol so the permission states can be tested without a camera.
protocol CameraService: AnyObject, Sendable {
    var session: AVCaptureSession { get }
    var authorization: CameraAuthorization { get }
    func requestAccess() async -> Bool
    /// Returns whether the camera has a flash.
    func start() async throws -> Bool
    func stop()
    /// Returns the encoded photo, including its orientation.
    func capturePhoto(flash: Bool) async throws -> Data
}

/// `@unchecked Sendable` is safe because everything mutable is only touched on `queue`.
final class DeviceCameraService: CameraService, @unchecked Sendable {
    let session = AVCaptureSession()

    /// Starting a session blocks, so all camera work happens on this queue and never on the main thread.
    private let queue = DispatchQueue(label: "PlantDoctor.camera", qos: .userInitiated)
    private let output = AVCapturePhotoOutput()
    private var device: AVCaptureDevice?
    /// AVFoundation holds its delegate weakly, so it is kept here until the photo arrives.
    private var activeCapture: PhotoCaptureDelegate?

    var authorization: CameraAuthorization {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: .authorized
        case .denied: .denied
        case .restricted: .restricted
        case .notDetermined: .notDetermined
        @unknown default: .denied
        }
    }

    func requestAccess() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .video)
    }

    func start() async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            queue.async {
                do {
                    try self.configureIfNeeded()
                    if !self.session.isRunning { self.session.startRunning() }
                    continuation.resume(returning: self.device?.hasFlash ?? false)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    func stop() {
        queue.async {
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    func capturePhoto(flash: Bool) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            queue.async {
                // Asking for a photo without a live connection raises an Objective-C exception, so check first.
                guard self.session.isRunning, let connection = self.output.connection(with: .video), connection.isActive else {
                    continuation.resume(throwing: PlantDoctorError.captureFailed)
                    return
                }
                if let device = self.device {
                    // Keeps photos upright even though the interface is locked to portrait.
                    let angle = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: nil).videoRotationAngleForHorizonLevelCapture
                    if connection.isVideoRotationAngleSupported(angle) { connection.videoRotationAngle = angle }
                }
                let settings = AVCapturePhotoSettings()
                if flash, self.output.supportedFlashModes.contains(.on) { settings.flashMode = .on }

                let delegate = PhotoCaptureDelegate { result in
                    continuation.resume(with: result)
                    self.queue.async { self.activeCapture = nil }
                }
                self.activeCapture = delegate
                self.output.capturePhoto(with: settings, delegate: delegate)
            }
        }
    }

    private func configureIfNeeded() throws {
        guard device == nil else { return }
        // The multi-lens cameras come first because they switch to macro on their own, which suits close-up leaves.
        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInTripleCamera, .builtInDualWideCamera, .builtInWideAngleCamera], mediaType: .video, position: .back
        )
        guard let camera = discovery.devices.first, let input = try? AVCaptureDeviceInput(device: camera) else {
            throw PlantDoctorError.cameraUnavailable
        }

        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .photo
        guard session.canAddInput(input), session.canAddOutput(output) else { throw PlantDoctorError.cameraUnavailable }
        session.addInput(input)
        session.addOutput(output)

        // Multi-lens cameras open on the ultra-wide lens. Zoom to the normal 1x view instead.
        if let normalZoom = camera.virtualDeviceSwitchOverVideoZoomFactors.first, (try? camera.lockForConfiguration()) != nil {
            camera.videoZoomFactor = CGFloat(truncating: normalZoom)
            camera.unlockForConfiguration()
        }
        device = camera
    }
}

private final class PhotoCaptureDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    private let completion: (Result<Data, Error>) -> Void

    init(completion: @escaping (Result<Data, Error>) -> Void) {
        self.completion = completion
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if error == nil, let data = photo.fileDataRepresentation() {
            completion(.success(data))
        } else {
            completion(.failure(PlantDoctorError.captureFailed))
        }
    }
}
