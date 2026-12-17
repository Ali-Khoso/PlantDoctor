import SwiftUI

struct LibraryView: View {
    @State private var model = LibraryViewModel()
    @Environment(AppDependencies.self) private var dependencies
    @Environment(\.appLanguage) private var language

    var body: some View {
        let repository = dependencies.repository
        let sections = model.sections(in: repository)

        NavigationStack {
            List(sections) { section in
                Section {
                    ForEach(section.labels, id: \.self) { label in
                        NavigationLink(value: AppRoute.details(label: label)) {
                            LibraryRow(label: label, name: repository.conditionName(for: label, in: language))
                        }
                    }
                } header: {
                    Text(verbatim: repository.plantName(for: section.labels.first ?? "", in: language))
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .textCase(nil)
                }
                .listRowBackground(Rectangle().fill(.thinMaterial))
            }
            .scrollContentBackground(.hidden)
            .appBackground()
            .overlay { if sections.isEmpty { noResults } }
            .navigationTitle(Text("Library"))
            .navigationDestination(for: AppRoute.self) { AppRouteView(route: $0) }
            .searchable(text: $model.searchText, prompt: Text("Plant or disease"))
        }
    }

    private var noResults: some View {
        ContentUnavailableView {
            Label("No matches", systemImage: "magnifyingglass")
        } description: {
            Text("Try another plant or disease name.")
        }
    }
}

private struct LibraryRow: View {
    let label: String
    let name: String

    var body: some View {
        let isHealthy = ClassLabelParser.parse(label).isHealthy
        HStack(spacing: 12) {
            CropIcon(label: label)
            Text(verbatim: name)
            Spacer(minLength: 8)
            Image(systemName: isHealthy ? ScanStatus.healthy.symbol : ScanStatus.diseased.symbol)
                .foregroundStyle(isHealthy ? Theme.healthy : Theme.disease)
                .font(.footnote)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 2)
    }
}
