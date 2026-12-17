import AVFoundation
import Foundation
import Testing
import UIKit
@testable import PlantDoctor

private struct StubClassifier: PlantClassifier {
    var isDemo = false
    var result: Result<[Prediction], PlantDoctorError>
    func modelInfo() async throws -> ModelInfo { ModelInfo(name: "Stub", version: "9") }
    func classify(_ image: UIImage, topK: Int) async throws -> [Prediction] { try result.get() }
}

@MainActor
struct ScanViewModelTests {
    private func sampleData() throws -> Data {
        try #require(SampleLeavesRow.data("sample_leaf_1"))
    }

    @Test func pickAnalyzeAndScanAgain() async throws {
        let model = ScanViewModel(classifier: StubClassifier(result: .success([Prediction(rawLabel: "Apple___healthy", confidence: 0.9)])), store: nil)
        await model.usePhoto(try sampleData())
        #expect(model.path == [.preview])

        await model.analyze()
        guard case .result(let result) = model.path.last else { Issue.record("No result shown"); return }
        #expect(result.status == .healthy)
        #expect(result.modelVersion == "9")

        model.scanAgain()
        #expect(model.path.isEmpty && model.photo == nil)
    }

    @Test func unreadablePhotoShowsAnError() async {
        let model = ScanViewModel(classifier: StubClassifier(result: .success([])), store: nil)
        await model.usePhoto(Data([1, 2, 3]))
        #expect(model.error == .imageUnreadable)
        #expect(model.path.isEmpty)
    }

    @Test func failedAnalysisStaysOnThePreview() async throws {
        let model = ScanViewModel(classifier: StubClassifier(result: .failure(.analysisFailed)), store: nil)
        await model.usePhoto(try sampleData())
        await model.analyze()
        #expect(model.error == .analysisFailed)
        #expect(model.path == [.preview])
        #expect(!model.isAnalyzing)
    }
}

private final class FakeCamera: CameraService, @unchecked Sendable {
    let session = AVCaptureSession()
    let authorization: CameraAuthorization
    let grantsAccess: Bool
    let hasCamera: Bool

    init(_ authorization: CameraAuthorization, grantsAccess: Bool = false, hasCamera: Bool = true) {
        self.authorization = authorization
        self.grantsAccess = grantsAccess
        self.hasCamera = hasCamera
    }

    func requestAccess() async -> Bool { grantsAccess }
    func start() async throws -> Bool {
        guard hasCamera else { throw PlantDoctorError.cameraUnavailable }
        return true
    }
    func stop() {}
    func capturePhoto(flash: Bool) async throws -> Data { throw PlantDoctorError.captureFailed }
}

@MainActor
struct CameraViewModelTests {
    @Test func permissionStates() async {
        let cases: [(FakeCamera, CameraViewModel.State)] = [
            (FakeCamera(.authorized), .ready),
            (FakeCamera(.notDetermined, grantsAccess: true), .ready),
            (FakeCamera(.notDetermined, grantsAccess: false), .denied),
            (FakeCamera(.denied), .denied),
            (FakeCamera(.restricted), .restricted),
            (FakeCamera(.authorized, hasCamera: false), .unavailable),
        ]
        for (camera, expected) in cases {
            let model = CameraViewModel(service: camera)
            await model.start()
            #expect(model.state == expected)
        }
    }

    @Test func failedCaptureReportsAnError() async {
        let model = CameraViewModel(service: FakeCamera(.authorized))
        await model.start()
        let data = await model.capture()
        #expect(data == nil)
        #expect(model.error == .captureFailed)
        #expect(!model.isCapturing)
    }
}
