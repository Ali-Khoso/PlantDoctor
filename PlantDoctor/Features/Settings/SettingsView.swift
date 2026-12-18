import SwiftUI

struct SettingsView: View {
    @AppStorage(AppSettings.languageKey) private var language = AppLanguage.system
    @AppStorage(AppSettings.saveScansKey) private var savesScans = true
    @State private var isConfirmingClear = false
    @State private var error: PlantDoctorError?
    @Environment(AppDependencies.self) private var dependencies

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        Picker(selection: $language) {
                            Text("System").tag(AppLanguage.system)
                            // Language names are always written in their own language.
                            Text(verbatim: "English").tag(AppLanguage.english)
                            Text(verbatim: "اردو").tag(AppLanguage.urdu)
                        } label: {
                            Label("Language", systemImage: "globe")
                        }
                        .accessibilityIdentifier("languagePicker")
                    }
                    Section {
                        Toggle(isOn: $savesScans) { Label("Save scans to history", systemImage: "square.and.arrow.down") }
                            .tint(Theme.buttonFill)
                        Button(role: .destructive) { isConfirmingClear = true } label: {
                            Label("Clear history", systemImage: "trash").foregroundStyle(Theme.severe)
                        }
                    }
                    Section {
                        NavigationLink { AboutView() } label: { Label("About", systemImage: "info.circle") }
                        NavigationLink { PrivacyView() } label: { Label("Privacy", systemImage: "hand.raised") }
                    }
                }
                .listRowBackground(Rectangle().fill(.thinMaterial))
            }
            .scrollContentBackground(.hidden)
            .appBackground()
            .navigationTitle(Text("Settings"))
            .clearHistoryDialog(isPresented: $isConfirmingClear) {
                do { try dependencies.store?.deleteAll() } catch { self.error = .saveFailed }
            }
        }
        .errorAlert($error)
    }
}

struct AboutView: View {
    @State private var model: ModelInfo?
    @Environment(AppDependencies.self) private var dependencies

    var body: some View {
        Form {
            Group {
                Section {
                    LabeledContent { Text(verbatim: appVersion) } label: { Text("App version") }
                    LabeledContent { Text(verbatim: model?.name ?? "–") } label: { Text("Model") }
                    LabeledContent { Text(verbatim: model?.version ?? "–") } label: { Text("Model version") }
                } footer: {
                    if dependencies.classifier.isDemo { Text("The demo model returns made-up results until the trained model is added.") }
                }
                Section {
                    Text("The model is designed for the PlantVillage dataset by Hughes and Salathé (2015), with 38 classes across 14 crops.")
                    if !dependencies.classifier.isDemo { Text("Sample leaf photos: PlantVillage dataset, CC BY-SA 3.0.") }
                } header: { Text("Dataset") }
                Section {
                    Text("The training photos show single leaves on plain backgrounds. Results on photos taken outdoors will be less accurate.")
                    Text("This is an AI estimate, not a professional diagnosis.")
                } header: { Text("Known limits") }
            }
            .listRowBackground(Rectangle().fill(.thinMaterial))
        }
        .scrollContentBackground(.hidden)
        .appBackground()
        .navigationTitle(Text("About"))
        .navigationBarTitleDisplayMode(.inline)
        .task { model = try? await dependencies.classifier.modelInfo() }
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        return "\(version) (\(build))"
    }
}

struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("All analysis happens on your device")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Label("Your photos are never uploaded.", systemImage: "iphone")
                Label("The app does not use the internet.", systemImage: "wifi.slash")
                Label("There are no accounts, ads or tracking.", systemImage: "person.crop.circle.badge.xmark")
                Label("Saved scans stay on this iPhone until you delete them.", systemImage: "clock.arrow.circlepath")
            }
            .glassCard()
            .padding(20)
        }
        .appBackground()
        .navigationTitle(Text("Privacy"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
