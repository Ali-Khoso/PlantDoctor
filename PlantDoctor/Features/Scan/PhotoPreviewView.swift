import SwiftUI

/// Lets the user check the photo before analyzing it.
struct PhotoPreviewView: View {
    let model: ScanViewModel

    var body: some View {
        ScrollView {
            if let photo = model.photo {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .overlay { if model.isAnalyzing { progress } }
                    .accessibilityLabel(Text("Selected leaf photo"))
                    .padding(20)
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                Button { Task { await model.analyze() } } label: {
                    Label("Analyze", systemImage: "sparkle.magnifyingglass").font(.headline).frame(maxWidth: .infinity, minHeight: 34)
                }
                .primaryButton()
                .disabled(model.isAnalyzing)
                .accessibilityIdentifier("analyze")

                Text("The photo stays on your iPhone.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .appBackground()
        .navigationTitle(Text("Your photo"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var progress: some View {
        VStack(spacing: 12) {
            ProgressView().controlSize(.large)
            Text("Looking at the leaf…").font(.subheadline.weight(.semibold))
        }
        .padding(24)
        .glassControl(in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
