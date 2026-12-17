import Foundation

/// A value that exists in both app languages.
struct Localized<Value: Codable & Sendable>: Codable, Sendable {
    let en: Value
    let ur: Value

    subscript(language: AppLanguage) -> Value {
        language.isUrdu ? ur : en
    }
}

enum Severity: String, Codable, Sendable {
    case none, low, moderate, high
}

/// One entry of `disease_info.json`.
struct DiseaseInfo: Codable, Sendable {
    let plantName: Localized<String>
    let displayName: Localized<String>
    let severity: Severity
    let overview: Localized<String>
    let symptoms: Localized<[String]>
    let causes: Localized<[String]>
    let treatment: Localized<[String]>
    let prevention: Localized<[String]>
    /// Filled in for healthy classes, which have tips instead of a treatment.
    let careTips: Localized<[String]>
}
