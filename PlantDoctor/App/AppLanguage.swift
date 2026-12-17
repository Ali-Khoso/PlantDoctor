import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system, english = "en", urdu = "ur"

    var id: String { rawValue }

    /// Whether content should be shown in Urdu, resolving `.system` to the language iOS picked for the app.
    var isUrdu: Bool {
        switch self {
        case .urdu: true
        case .english: false
        case .system: Bundle.main.preferredLocalizations.first?.hasPrefix("ur") ?? false
        }
    }

    /// `nil` means "follow the system".
    var locale: Locale? {
        switch self {
        case .system: nil
        case .english: Locale(identifier: "en")
        case .urdu: Locale(identifier: "ur")
        }
    }
}

private struct AppLanguageKey: EnvironmentKey {
    static let defaultValue = AppLanguage.system
}

extension EnvironmentValues {
    /// The language for content that comes from `disease_info.json`.
    var appLanguage: AppLanguage {
        get { self[AppLanguageKey.self] }
        set { self[AppLanguageKey.self] = newValue }
    }
}
