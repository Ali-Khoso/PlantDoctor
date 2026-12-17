import Foundation

/// Turns a raw model label such as `Tomato___Early_blight` into readable parts.
enum ClassLabelParser {
    struct ParsedLabel: Equatable, Sendable {
        let plant: String
        let condition: String
        let isHealthy: Bool
    }

    static func parse(_ rawLabel: String) -> ParsedLabel {
        let parts = rawLabel.components(separatedBy: "___")
        let plant = clean(parts[0])
        let condition = parts.count > 1 ? clean(parts.dropFirst().joined(separator: " ")) : ""
        return ParsedLabel(
            plant: plant,
            condition: condition,
            isHealthy: condition.caseInsensitiveCompare("healthy") == .orderedSame
        )
    }

    private static func clean(_ text: String) -> String {
        text.replacingOccurrences(of: "_", with: " ").trimmingCharacters(in: .whitespaces)
    }
}
