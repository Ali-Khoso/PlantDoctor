import SwiftUI

extension ScanStatus {
    var title: LocalizedStringKey {
        switch self {
        case .healthy: "Healthy"
        case .diseased: "Disease detected"
        case .unsure: "Not sure"
        }
    }

    var symbol: String {
        switch self {
        case .healthy: "checkmark.seal.fill"
        case .diseased: "exclamationmark.triangle.fill"
        case .unsure: "questionmark.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .healthy: Theme.healthy
        case .diseased: Theme.disease
        case .unsure: Theme.unsure
        }
    }
}

/// Uses an icon and text as well as color, so it does not rely on color alone.
struct StatusChip: View {
    let status: ScanStatus

    var body: some View {
        Label(status.title, systemImage: status.symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(status.color)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(status.color.opacity(0.14), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct DemoBadge: View {
    var body: some View {
        Label("Demo model: results are not real", systemImage: "flask.fill")
            .font(.footnote.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .glassControl(in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .dynamicTypeSize(...DynamicTypeSize.accessibility1) // it floats over the photo, so it must stay small
    }
}

struct ConfidenceBar: View {
    let value: Double
    let color: Color

    var body: some View {
        Capsule()
            .fill(color.opacity(0.18))
            .overlay {
                // Scaling from the leading edge keeps the bar correct in right-to-left layouts too.
                GeometryReader { proxy in
                    Capsule().fill(color).frame(width: max(8, proxy.size.width * value))
                }
            }
            .frame(height: 8)
            .accessibilityHidden(true)
    }
}

/// Always rounds down, so 59.8% is never shown as the 60% that counts as confident.
struct ConfidenceText: View {
    let value: Double

    var body: some View {
        Text((value * 100 + 1e-9).rounded(.down) / 100, format: .percent.precision(.fractionLength(0)))
            .monospacedDigit()
    }
}

/// A quick visual cue for each crop.
struct CropIcon: View {
    let label: String
    var size: CGFloat = 44

    private static let emoji = [
        "Apple": "🍎", "Blueberry": "🫐", "Cherry (including sour)": "🍒", "Corn (maize)": "🌽", "Grape": "🍇",
        "Orange": "🍊", "Peach": "🍑", "Pepper, bell": "🫑", "Potato": "🥔", "Soybean": "🫘",
        "Strawberry": "🍓", "Tomato": "🍅",
    ]

    var body: some View {
        Group {
            if let emoji = Self.emoji[ClassLabelParser.parse(label).plant] {
                Text(verbatim: emoji).font(.system(size: size * 0.54))
            } else {
                Image(systemName: "leaf.fill").font(.system(size: size * 0.42)).foregroundStyle(Theme.accent)
            }
        }
        .frame(width: size, height: size)
        .background(Theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
        .accessibilityHidden(true)
    }
}
