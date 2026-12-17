import UIKit

@MainActor
enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }

    static func result(_ status: ScanStatus) {
        UINotificationFeedbackGenerator().notificationOccurred(status == .healthy ? .success : .warning)
    }
}
