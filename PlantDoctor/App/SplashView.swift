import SwiftUI

/// Starts as an exact copy of the system launch screen, so the hand-over is invisible, then adds the name.
struct SplashView: View {
    @State private var isShown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Theme.launchBackground
            AppBackground().opacity(isShown ? 1 : 0)
            Image("LaunchPlant")
                .scaleEffect(isShown && !reduceMotion ? 1.08 : 1, anchor: .bottom)
                // An overlay keeps the plant centered, exactly where the launch screen draws it.
                .overlay(alignment: .bottom) {
                    VStack(spacing: 6) {
                        Text("Plant Doctor").font(.largeTitle.bold())
                        Text("Healthy plants start here").font(.subheadline).foregroundStyle(.secondary)
                    }
                    .fixedSize()
                    .opacity(isShown ? 1 : 0)
                    .offset(y: isShown || reduceMotion ? 96 : 110)
                }
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Plant Doctor"))
        .onAppear { withAnimation(.spring(duration: 0.8, bounce: 0.3)) { isShown = true } }
    }
}
