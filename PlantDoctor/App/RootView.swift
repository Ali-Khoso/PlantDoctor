import SwiftUI

struct RootView: View {
    @Bindable var dependencies: AppDependencies

    var body: some View {
        TabView {
            ScanHomeView(model: dependencies.scan)
                .tabItem { Label("Scan", systemImage: "camera.viewfinder") }
            history.tabItem { Label("History", systemImage: "clock.arrow.circlepath") }
            LibraryView().tabItem { Label("Library", systemImage: "books.vertical") }
            Text("Settings").tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(Theme.accent)
        .environment(dependencies)
        .errorAlert($dependencies.startupError)
    }

    @ViewBuilder
    private var history: some View {
        if let container = dependencies.container {
            HistoryView().modelContainer(container)
        } else {
            ContentUnavailableView("History is not available", systemImage: "exclamationmark.triangle")
        }
    }
}
