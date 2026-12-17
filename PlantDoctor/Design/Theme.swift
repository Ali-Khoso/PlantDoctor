import SwiftUI

/// Colors used across the app. Each one adapts to light and dark mode.
enum Theme {
    static let accent = dynamic(light: 0x127A46, dark: 0x6FD88F)
    static let healthy = dynamic(light: 0x127A46, dark: 0x6FD88F)
    static let disease = dynamic(light: 0xB3430E, dark: 0xFF9F5A)
    static let severe = dynamic(light: 0xB3261E, dark: 0xFF8A80)
    static let unsure = dynamic(light: 0x55605A, dark: 0xB4C0B9)

    /// Filled buttons keep white text readable in both modes.
    static let buttonFill = dynamic(light: 0x127A46, dark: 0x1B7F46)

    static let launchBackground = dynamic(light: 0xEAF6E6, dark: 0x0B1711)
    static let glowTop = dynamic(light: 0xBFE8A8, dark: 0x1D4A33)
    static let glowBottom = dynamic(light: 0xA9DFC6, dark: 0x123B35)

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat(hex >> 16 & 0xFF) / 255,
            green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
