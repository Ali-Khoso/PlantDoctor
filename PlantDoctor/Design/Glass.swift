import SwiftUI

// Translucent styling that follows Apple's guidance: Liquid Glass for controls, quieter materials for content.
// iOS 26 gets real Liquid Glass. Earlier versions, and Xcode versions without it, get system materials.
// Both adapt automatically to "Reduce Transparency" and "Increase Contrast".

extension View {
    /// Floating controls such as chips, badges and camera buttons.
    @ViewBuilder
    func glassControl(in shape: some Shape = Capsule(), interactive: Bool = false) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26, *) {
            glassEffect(.regular.interactive(interactive), in: shape)
        } else {
            background(.ultraThinMaterial, in: shape)
        }
        #else
        background(.ultraThinMaterial, in: shape)
        #endif
    }

    /// Cards that hold text. A thicker material keeps long passages readable.
    func glassCard(cornerRadius: CGFloat = 24, padding: CGFloat = 18) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.thinMaterial, in: shape)
            .overlay { shape.strokeBorder(.white.opacity(0.22), lineWidth: 1) }
    }

    /// The main action on a screen.
    @ViewBuilder
    func primaryButton() -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26, *) {
            buttonStyle(.glassProminent).controlSize(.large).tint(Theme.buttonFill)
        } else {
            buttonStyle(.borderedProminent).buttonBorderShape(.capsule).controlSize(.large).tint(Theme.buttonFill)
        }
        #else
        buttonStyle(.borderedProminent).buttonBorderShape(.capsule).controlSize(.large).tint(Theme.buttonFill)
        #endif
    }

    @ViewBuilder
    func secondaryButton() -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26, *) {
            buttonStyle(.glass).controlSize(.large)
        } else {
            buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.large)
        }
        #else
        buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.large)
        #endif
    }

    /// Puts the app's soft green backdrop behind a screen. Glass needs some color behind it to look like glass.
    func appBackground() -> some View {
        background { AppBackground() }
    }
}

/// Gradients only, with no blur, so it costs almost nothing to draw while scrolling.
struct AppBackground: View {
    var body: some View {
        ZStack {
            Theme.launchBackground
            RadialGradient(colors: [Theme.glowTop, Theme.glowTop.opacity(0)], center: .topLeading, startRadius: 0, endRadius: 420)
            RadialGradient(colors: [Theme.glowBottom, Theme.glowBottom.opacity(0)], center: .bottomTrailing, startRadius: 0, endRadius: 460)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
