import Foundation

/// `@AppStorage` keys, kept together so a view and a service can never disagree on a name.
enum AppSettings {
    static let saveScansKey = "saveScans"
    static let languageKey = "appLanguage"
    static let onboardingKey = "hasSeenOnboarding"

    /// On until the user turns it off.
    static var savesScans: Bool {
        UserDefaults.standard.object(forKey: saveScansKey) as? Bool ?? true
    }
}

enum FeatureFlags {
    /// Turn on once a real `PlantAssistant` exists.
    static let assistantEnabled = false
}
