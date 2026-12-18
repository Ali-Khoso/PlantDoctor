import PhotosUI
import SwiftUI

struct ScanHomeView: View {
    @Bindable var model: ScanViewModel
    @State private var pickedItem: PhotosPickerItem?
    /// Exists only while the camera is open, so the capture session is released afterwards.
    @State private var camera: CameraViewModel?

    var body: some View {
        NavigationStack(path: $model.path) {
            ScrollView {
                VStack(spacing: 22) {
                    hero
                    actions
                    if showsSamples { SampleLeavesRow(isDemo: model.classifier.isDemo) { data in Task { await model.usePhoto(data) } } }
                    tips
                }
                .padding(20)
            }
            .appBackground()
            .navigationTitle(Text("Plant Doctor"))
            .navigationDestination(for: AppRoute.self) { AppRouteView(route: $0) }
        }
        .fullScreenCover(item: $camera) { camera in
            CameraView(model: camera) { data in Task { await model.usePhoto(data) } }
        }
        .onChange(of: pickedItem) { _, item in
            guard let item else { return }
            pickedItem = nil // lets the same photo be picked again
            Task { await model.usePhoto(try? await item.loadTransferable(type: Data.self)) }
        }
        .errorAlert($model.error)
    }

    private var hero: some View {
        VStack(spacing: 8) {
            Image("LaunchPlant")
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 190)
                .accessibilityHidden(true)
            Text("Check a leaf in seconds")
                .font(.title2.bold())
                .multilineTextAlignment(.center)
            Text("Take a photo to find out what may be wrong and how to help your plant.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if model.classifier.isDemo { DemoBadge().padding(.top, 6) }
        }
        .frame(maxWidth: .infinity)
    }

    private var actions: some View {
        VStack(spacing: 12) {
            Button { camera = CameraViewModel() } label: {
                Label("Take Photo", systemImage: "camera.fill").font(.headline).frame(maxWidth: .infinity, minHeight: 34)
            }
            .primaryButton()
            .accessibilityIdentifier("takePhoto")

            PhotosPicker(selection: $pickedItem, matching: .images) {
                Label("Choose from Library", systemImage: "photo.on.rectangle").font(.headline).frame(maxWidth: .infinity, minHeight: 34)
            }
            .secondaryButton()
            .accessibilityIdentifier("choosePhoto")
        }
        .disabled(model.isLoadingPhoto)
        .overlay { if model.isLoadingPhoto { ProgressView().controlSize(.large) } }
    }

    private var tips: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("For the best result").font(.headline)
            Label("Use one leaf and fill the frame", systemImage: "leaf")
            Label("Find bright, even light", systemImage: "sun.max")
            Label("Hold steady and keep it sharp", systemImage: "camera.metering.center.weighted")
        }
        .font(.subheadline)
        .glassCard()
    }

    /// Samples help in the Simulator, which has no camera. Release builds with the real model hide them.
    private var showsSamples: Bool {
        #if DEBUG
        true
        #else
        model.classifier.isDemo
        #endif
    }
}

struct SampleLeavesRow: View {
    let isDemo: Bool
    let onSelect: (Data?) -> Void

    private static let drawings = (1...6).map { "sample_leaf_\($0)" }
    private static let photos = (1...10).map { String(format: "reference_%02d", $0) }

    /// The real model only makes sense of real photos, so the drawings are for the demo model.
    private var names: [String] { isDemo ? Self.drawings : Self.photos }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Try a sample leaf").font(.headline)
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(Array(names.enumerated()), id: \.element) { index, name in
                        Button { onSelect(Self.data(name)) } label: {
                            SampleThumbnail(name: name)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("Sample leaf \(index + 1)"))
                        .accessibilityIdentifier("sample_leaf_\(index + 1)")
                    }
                }
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    static func data(_ name: String) -> Data? {
        Bundle.main.url(forResource: name, withExtension: "jpg").flatMap { try? Data(contentsOf: $0) }
    }
}

private struct SampleThumbnail: View {
    let name: String
    @State private var image: UIImage?

    var body: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(Theme.accent.opacity(0.12))
            .overlay { if let image { Image(uiImage: image).resizable().scaledToFill() } }
            .frame(width: 84, height: 84)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .task {
                guard image == nil, let data = SampleLeavesRow.data(name) else { return }
                image = await ImageResizer.downsampleInBackground(data, maxPixelSize: 252)
            }
    }
}
