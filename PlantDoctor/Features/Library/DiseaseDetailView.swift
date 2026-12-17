import SwiftUI

struct DiseaseDetailView: View {
    let label: String

    @State private var isAssistantOpen = false
    @Environment(AppDependencies.self) private var dependencies
    @Environment(\.appLanguage) private var language

    var body: some View {
        let repository = dependencies.repository
        ScrollView {
            if let info = repository.info(for: label) {
                VStack(spacing: 18) {
                    header(info)
                    card("Overview", symbol: "text.alignleft") { Text(verbatim: info.overview[language]) }
                    list("Care tips", symbol: "heart", items: info.careTips[language])
                    list(isHealthy ? "Signs of a healthy plant" : "Symptoms", symbol: "eye", items: info.symptoms[language])
                    list("Causes", symbol: "microbe", items: info.causes[language])
                    list("Treatment", symbol: "cross.case", items: info.treatment[language], isNumbered: true)
                    list("Prevention", symbol: "shield.lefthalf.filled", items: info.prevention[language])
                    if FeatureFlags.assistantEnabled { assistantButton }
                    if !isHealthy { advice }
                }
                .padding(20)
            }
        }
        .appBackground()
        .navigationTitle(isHealthy ? Text("Healthy plant care tips") : Text(verbatim: repository.conditionName(for: label, in: language)))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isAssistantOpen) { AssistantView(prediction: Prediction(rawLabel: label, confidence: 1)) }
    }

    private var isHealthy: Bool { ClassLabelParser.parse(label).isHealthy }

    private func header(_ info: DiseaseInfo) -> some View {
        HStack(spacing: 16) {
            CropIcon(label: label, size: 72)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: isHealthy ? info.plantName[language] : info.displayName[language])
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                if !isHealthy {
                    Text(verbatim: info.plantName[language]).foregroundStyle(.secondary)
                }
                SeverityChip(severity: info.severity).padding(.top, 2)
            }
        }
        .glassCard()
    }

    /// Draws nothing when there are no items, so every class can share the same layout.
    @ViewBuilder
    private func list(_ title: LocalizedStringKey, symbol: String, items: [String], isNumbered: Bool = false) -> some View {
        if !items.isEmpty {
            card(title, symbol: symbol) {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            if isNumbered {
                                Text(index + 1, format: .number).font(.subheadline.bold().monospacedDigit()).foregroundStyle(Theme.accent)
                            } else {
                                Image(systemName: "circle.fill").font(.system(size: 6)).foregroundStyle(Theme.accent).accessibilityHidden(true)
                            }
                            Text(verbatim: item)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    private func card(_ title: LocalizedStringKey, symbol: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label { Text(title) } icon: { Image(systemName: symbol).foregroundStyle(Theme.accent) }
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            content().fixedSize(horizontal: false, vertical: true)
        }
        .glassCard()
    }

    private var assistantButton: some View {
        Button { isAssistantOpen = true } label: {
            Label("Ask about this disease", systemImage: "bubble.left.and.text.bubble.right").frame(maxWidth: .infinity, minHeight: 34)
        }
        .secondaryButton()
    }

    private var advice: some View {
        Label("General guidance only. For serious cases, ask your local agricultural extension officer.", systemImage: "info.circle")
            .font(.footnote)
            .foregroundStyle(.secondary)
    }
}

private struct SeverityChip: View {
    let severity: Severity

    var body: some View {
        Text(title)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(color.opacity(0.14), in: Capsule())
    }

    private var title: LocalizedStringKey {
        switch severity {
        case .none: "Healthy"
        case .low: "Low severity"
        case .moderate: "Moderate severity"
        case .high: "High severity"
        }
    }

    private var color: Color {
        switch severity {
        case .none, .low: Theme.healthy
        case .moderate: Theme.disease
        case .high: Theme.severe
        }
    }
}
