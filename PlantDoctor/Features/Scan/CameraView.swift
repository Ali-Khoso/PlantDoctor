import AVFoundation
import SwiftUI

struct CameraView: View {
    @Bindable var model: CameraViewModel
    let onCapture: (Data) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            switch model.state {
            case .starting: ProgressView().tint(.white).controlSize(.large)
            case .ready: live
            case .denied:
                message("Camera access is off", "Turn on camera access in Settings to scan leaves, or choose a photo from your library.", symbol: "camera.fill", showsSettings: true)
            case .restricted:
                message("Camera is restricted", "This iPhone does not allow camera use. You can still choose a photo from your library.", symbol: "lock.fill")
            case .unavailable:
                message("No camera found", "Choose a photo from your library instead.", symbol: "camera.fill")
            }
        }
        .overlay(alignment: .topLeading) { closeButton }
        .environment(\.colorScheme, .dark) // controls sit on live video, so keep them light on dark
        .task { await model.start() }
        .onDisappear { model.stop() }
        .onChange(of: scenePhase) { _, phase in
            // Coming back from Settings may have changed the permission.
            if phase == .active, model.state != .ready { Task { await model.start() } }
        }
        .errorAlert($model.error)
    }

    private var live: some View {
        ZStack {
            CameraPreview(session: model.service.session)
                .ignoresSafeArea()
                .accessibilityLabel(Text("Camera preview"))
            FramingGuide()
            VStack {
                Spacer()
                controls
            }
            .padding(.bottom, 24)
        }
    }

    private var controls: some View {
        HStack {
            Color.clear.frame(width: 56, height: 56)
            Spacer()
            Button {
                Haptics.tap()
                Task {
                    guard let data = await model.capture() else { return }
                    dismiss()
                    onCapture(data)
                }
            } label: {
                ZStack {
                    Circle().strokeBorder(.white, lineWidth: 4).frame(width: 78, height: 78)
                    Circle().fill(.white).frame(width: 62, height: 62)
                    if model.isCapturing { ProgressView().tint(.black) }
                }
            }
            .disabled(model.isCapturing)
            .accessibilityLabel(Text("Take Photo"))
            Spacer()
            Button { model.isFlashOn.toggle() } label: {
                Image(systemName: model.isFlashOn ? "bolt.fill" : "bolt.slash.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(model.isFlashOn ? .yellow : .white)
                    .frame(width: 56, height: 56)
                    .glassControl(in: Circle(), interactive: true)
            }
            .opacity(model.hasFlash ? 1 : 0)
            .disabled(!model.hasFlash)
            .accessibilityLabel(Text("Flash"))
            .accessibilityValue(model.isFlashOn ? Text("On") : Text("Off"))
        }
        .padding(.horizontal, 32)
    }

    private var closeButton: some View {
        Button { dismiss() } label: {
            Image(systemName: "xmark")
                .font(.system(size: 17, weight: .semibold)) // fixed, because the round button does not grow
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .glassControl(in: Circle(), interactive: true)
        }
        .accessibilityLabel(Text("Close camera"))
        .padding(.leading, 16)
        .padding(.top, 8)
    }

    private func message(_ title: LocalizedStringKey, _ detail: LocalizedStringKey, symbol: String, showsSettings: Bool = false) -> some View {
        ContentUnavailableView {
            Label(title, systemImage: symbol)
        } description: {
            Text(detail)
        } actions: {
            if showsSettings, let url = URL(string: UIApplication.openSettingsURLString) {
                Button("Open Settings") { openURL(url) }.primaryButton()
            }
        }
    }
}

/// Dims everything except a centered square, the part of the photo the model looks at.
private struct FramingGuide: View {
    private let shape = RoundedRectangle(cornerRadius: 36, style: .continuous)

    var body: some View {
        ZStack {
            Color.black.opacity(0.38)
                .overlay { shape.padding(28).aspectRatio(1, contentMode: .fit).blendMode(.destinationOut) }
                .compositingGroup()
                .ignoresSafeArea()
            shape.strokeBorder(.white.opacity(0.9), lineWidth: 3)
                .padding(28)
                .aspectRatio(1, contentMode: .fit)
                .overlay(alignment: .top) {
                    Text("Place the leaf inside the frame")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .glassControl()
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        .offset(y: -28)
                }
        }
        .allowsHitTesting(false)
    }
}

/// SwiftUI has no camera preview of its own, so this wraps the AVFoundation layer.
private struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    }

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        let layer = view.layer as? AVCaptureVideoPreviewLayer
        layer?.session = session
        layer?.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {}
}
