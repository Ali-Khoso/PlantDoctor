import SwiftUI

extension View {
    /// Applies the in-app language right away, without a restart.
    func appLanguage(_ language: AppLanguage) -> some View {
        self
            .environment(\.appLanguage, language)
            .transformEnvironment(\.locale) { locale in
                if let chosen = language.locale { locale = chosen }
            }
            .transformEnvironment(\.layoutDirection) { direction in
                if language != .system { direction = language.isUrdu ? .rightToLeft : .leftToRight }
            }
            .background { WindowDirection(language: language).accessibilityHidden(true) }
    }
}

/// Navigation and tab bars are drawn by UIKit, which takes its direction from the window and not from SwiftUI.
private struct WindowDirection: UIViewRepresentable {
    let language: AppLanguage

    final class ProbeView: UIView {
        var language = AppLanguage.system { didSet { apply() } }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            apply()
        }

        private func apply() {
            guard let window else { return }
            if language == .system {
                window.traitOverrides.remove(UITraitLayoutDirection.self)
            } else {
                window.traitOverrides.layoutDirection = language.isUrdu ? .rightToLeft : .leftToRight
            }
        }
    }

    func makeUIView(context: Context) -> ProbeView {
        let view = ProbeView()
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: ProbeView, context: Context) {
        view.language = language
    }
}
