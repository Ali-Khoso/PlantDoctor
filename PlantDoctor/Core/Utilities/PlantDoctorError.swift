import SwiftUI

/// Everything that can go wrong, with a friendly message for each case.
enum PlantDoctorError: Error, Equatable {
    case dataUnavailable
    case imageUnreadable
    case modelUnavailable
    case analysisFailed
    case cameraUnavailable
    case captureFailed
    case saveFailed

    /// A `LocalizedStringKey` (not a `String`) so the text follows the in-app language.
    var message: LocalizedStringKey {
        switch self {
        case .dataUnavailable: "The plant library could not be loaded. Please reinstall the app."
        case .imageUnreadable: "This photo could not be opened. Please try another one."
        case .modelUnavailable: "The plant model could not be loaded. Please restart the app."
        case .analysisFailed: "The photo could not be analyzed. Please try again."
        case .cameraUnavailable: "The camera is not available on this device."
        case .captureFailed: "The photo could not be taken. Please try again."
        case .saveFailed: "Your history could not be updated. Please try again."
        }
    }
}

extension View {
    /// Shows `error` in an alert and clears it when dismissed.
    func errorAlert(_ error: Binding<PlantDoctorError?>) -> some View {
        alert(
            Text("Something went wrong"),
            isPresented: Binding(get: { error.wrappedValue != nil }, set: { if !$0 { error.wrappedValue = nil } }),
            presenting: error.wrappedValue
        ) { _ in
            Button("OK", role: .cancel) {}
        } message: { error in
            Text(error.message)
        }
    }
}
