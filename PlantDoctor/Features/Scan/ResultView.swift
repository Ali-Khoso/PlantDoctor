import SwiftUI

struct ResultView: View {
    let result: ScanResult
    /// `nil` when the scan was opened from history.
    var scan: ScanViewModel?

    @Environment(AppDependencies.self) private var dependencies
    @Environment(\.appLanguage) private var language

    private var repository: any DiseaseRepository { dependencies.repository }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                photo
                summary
                if result.status == .unsure { retakeAdvice }
                if !otherPredictions.isEmpty { otherMatches }
                actions
                disclaimer
            }
            .padding(20)
        }
        .appBackground()
        .navigationTitle(Text("Result"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var photo: some View {
        Color.clear
            .frame(height: 260)
            .overlay { Image(uiImage: result.image).resizable().scaledToFill() }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(alignment: .bottom) { if result.isDemo { DemoBadge().padding(12) } }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Scanned leaf photo"))
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 12) {
            StatusChip(status: result.status)
            if result.status == .unsure {
                // Never name a disease as the answer when the model is guessing.
                Text("We could not identify this leaf with confidence.")
                    .font(.title3.bold())
                    .accessibilityIdentifier("resultTitle")
            } else if let top = result.top {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: repository.conditionName(for: top.rawLabel, in: language))
                        .font(.title.bold())
                        .accessibilityIdentifier("resultTitle")
                    Text(verbatim: repository.plantName(for: top.rawLabel, in: language))
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                VStack(spacing: 6) {
                    // Falls back to two lines when very large text does not fit on one.
                    ViewThatFits(in: .horizontal) {
                        HStack { confidenceLabel; Spacer(); confidenceValue(top) }
                        VStack(alignment: .leading) { confidenceLabel; confidenceValue(top) }
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .font(.subheadline)
                    ConfidenceBar(value: top.confidence, color: result.status.color)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .glassCard()
    }

    private var confidenceLabel: some View {
        Text("Confidence").foregroundStyle(.secondary).lineLimit(1)
    }

    private func confidenceValue(_ prediction: Prediction) -> some View {
        ConfidenceText(value: prediction.confidence).fontWeight(.semibold)
    }

    private var retakeAdvice: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Try another photo").font(.headline)
            Label("Move to better light", systemImage: "sun.max")
            Label("Get closer to the leaf", systemImage: "arrow.up.left.and.arrow.down.right")
            Label("Let one leaf fill the frame", systemImage: "leaf")
        }
        .font(.subheadline)
        .glassCard()
    }

    /// When unsure, the top guess is listed here with the others instead of being shown as the answer.
    private var otherPredictions: ArraySlice<Prediction> {
        result.status == .unsure ? result.predictions[...] : result.predictions.dropFirst()
    }

    private var otherMatches: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(result.status == .unsure ? "Possible matches" : "Other possibilities").font(.headline)
            ForEach(otherPredictions) { prediction in
                NavigationLink(value: AppRoute.details(label: prediction.rawLabel)) {
                    PredictionRow(prediction: prediction, repository: repository)
                }
                .buttonStyle(.plain)
            }
        }
        .glassCard()
    }

    private var actions: some View {
        VStack(spacing: 12) {
            if result.status != .unsure, let top = result.top {
                NavigationLink(value: AppRoute.details(label: top.rawLabel)) {
                    Label("View Details", systemImage: "doc.text.magnifyingglass").font(.headline).frame(maxWidth: .infinity, minHeight: 34)
                }
                .primaryButton()
                .accessibilityIdentifier("viewDetails")
            }
            if let scan {
                let isSaved = scan.savedIDs.contains(result.id)
                Button { Task { await scan.save(result) } } label: {
                    Label(isSaved ? "Saved to History" : "Save to History", systemImage: isSaved ? "checkmark" : "square.and.arrow.down")
                        .font(.headline).frame(maxWidth: .infinity, minHeight: 34)
                }
                .secondaryButton()
                .disabled(isSaved)

                Button { scan.scanAgain() } label: {
                    Label("Scan Again", systemImage: "arrow.counterclockwise").font(.headline).frame(maxWidth: .infinity, minHeight: 34)
                }
                .secondaryButton()
                .accessibilityIdentifier("scanAgain")
            }
        }
    }

    private var disclaimer: some View {
        Label("This is an AI estimate, not a professional diagnosis.", systemImage: "info.circle")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
            .accessibilityIdentifier("disclaimer")
    }
}

struct PredictionRow: View {
    let prediction: Prediction
    let repository: any DiseaseRepository
    @Environment(\.appLanguage) private var language

    var body: some View {
        HStack(spacing: 12) {
            CropIcon(label: prediction.rawLabel, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: repository.conditionName(for: prediction.rawLabel, in: language)).font(.subheadline.weight(.semibold))
                Text(verbatim: repository.plantName(for: prediction.rawLabel, in: language)).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            ConfidenceText(value: prediction.confidence).font(.subheadline).foregroundStyle(.secondary)
            Image(systemName: "chevron.forward").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
