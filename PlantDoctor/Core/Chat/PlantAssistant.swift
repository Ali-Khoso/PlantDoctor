import Foundation

/// The seam for a future plant-care chatbot (a fine-tuned Roman Urdu model, hosted or on-device).
/// Add a new type that conforms to this, use it in `AssistantView`, and turn on `FeatureFlags.assistantEnabled`.
protocol PlantAssistant: Sendable {
    func reply(to question: String, context: Prediction?, language: AppLanguage) async throws -> String
}

struct PlaceholderAssistant: PlantAssistant {
    func reply(to question: String, context: Prediction?, language: AppLanguage) async throws -> String {
        Localized(en: "Coming soon", ur: "جلد آ رہا ہے")[language]
    }
}
