import SwiftUI

/// PLACEHOLDER: stands in for the future chatbot. Hidden while `FeatureFlags.assistantEnabled` is false.
struct AssistantView: View {
    let prediction: Prediction?
    var assistant: any PlantAssistant = PlaceholderAssistant()

    @State private var reply = ""
    @Environment(\.appLanguage) private var language

    var body: some View {
        ContentUnavailableView {
            Label("Plant assistant", systemImage: "bubble.left.and.text.bubble.right")
        } description: {
            Text(verbatim: reply)
        }
        .task { reply = (try? await assistant.reply(to: "", context: prediction, language: language)) ?? "" }
    }
}
