import SwiftData
import SwiftUI

struct HistoryView: View {
    @Query(sort: \ScanRecord.date, order: .reverse) private var records: [ScanRecord]
    @State private var model = HistoryViewModel()
    @State private var isConfirmingClear = false
    @Environment(AppDependencies.self) private var dependencies

    var body: some View {
        let visible = model.filter(records, using: dependencies.repository)

        NavigationStack {
            List {
                ForEach(visible) { record in
                    NavigationLink(value: AppRoute.savedScan(record.id)) {
                        HistoryRow(record: record, repository: dependencies.repository)
                    }
                    .swipeActions {
                        Button(role: .destructive) { model.delete([record], from: dependencies.store) } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
                .listRowBackground(Rectangle().fill(.thinMaterial))
            }
            .scrollContentBackground(.hidden)
            .appBackground()
            .overlay { if visible.isEmpty { emptyState } }
            .navigationTitle(Text("History"))
            .navigationDestination(for: AppRoute.self) { AppRouteView(route: $0) }
            .searchable(text: $model.searchText, prompt: Text("Plant or disease"))
            .toolbar {
                if !records.isEmpty {
                    Button { isConfirmingClear = true } label: { Label("Clear all", systemImage: "trash") }
                }
            }
            .clearHistoryDialog(isPresented: $isConfirmingClear) { model.clearAll(in: dependencies.store) }
        }
        .errorAlert($model.error)
    }

    @ViewBuilder
    private var emptyState: some View {
        if records.isEmpty {
            ContentUnavailableView {
                Label("No scans yet", systemImage: "leaf")
            } description: {
                Text("Scan a leaf and it will appear here.")
            }
        } else {
            ContentUnavailableView {
                Label("No matches", systemImage: "magnifyingglass")
            } description: {
                Text("Try another plant or disease name.")
            }
        }
    }
}

extension View {
    /// Shared by History and Settings, so both ask the same question.
    func clearHistoryDialog(isPresented: Binding<Bool>, onConfirm: @escaping () -> Void) -> some View {
        confirmationDialog(Text("Delete all saved scans?"), isPresented: isPresented, titleVisibility: .visible) {
            Button("Delete All", role: .destructive, action: onConfirm)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
    }
}

private struct HistoryRow: View {
    let record: ScanRecord
    let repository: any DiseaseRepository
    @Environment(\.appLanguage) private var language
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let status = ScanStatus(top: record.topPrediction)
        // Side by side normally, stacked when the text is very large.
        let row = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 14))
        let caption = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 8))
        row {
            RecordThumbnail(record: record)
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Image(systemName: status.symbol).font(.subheadline).foregroundStyle(status.color).accessibilityHidden(true)
                    if status == .unsure {
                        Text("Not sure")
                    } else {
                        Text(verbatim: repository.conditionName(for: record.topLabel, in: language))
                    }
                }
                .font(.headline)
                if status != .unsure {
                    Text(verbatim: repository.plantName(for: record.topLabel, in: language)).font(.subheadline)
                }
                caption {
                    Text(record.date, format: .dateTime.day().month().year().hour().minute())
                        .fixedSize(horizontal: false, vertical: true)
                    ConfidenceText(value: record.topConfidence)
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

/// Decodes a small copy once and caches it, so long lists scroll smoothly.
private struct RecordThumbnail: View {
    let record: ScanRecord
    @State private var image: UIImage?

    private static let cache: NSCache<NSUUID, UIImage> = {
        let cache = NSCache<NSUUID, UIImage>()
        cache.countLimit = 200
        return cache
    }()

    var body: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Theme.accent.opacity(0.12))
            .overlay { if let image { Image(uiImage: image).resizable().scaledToFill() } }
            .frame(width: 64, height: 64)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .accessibilityHidden(true)
            .task(id: record.id) {
                let key = record.id as NSUUID
                if let cached = Self.cache.object(forKey: key) { image = cached; return }
                guard let small = await ImageResizer.downsampleInBackground(record.imageData, maxPixelSize: 192) else { return }
                Self.cache.setObject(small, forKey: key)
                image = small
            }
    }
}
