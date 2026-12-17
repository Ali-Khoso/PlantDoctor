import SwiftUI

struct RootView: View {
    @Bindable var dependencies: AppDependencies

    var body: some View {
        TabView {
            ScanHomeView(model: dependencies.scan)
                .tabItem { Label("Scan", systemImage: "camera.viewfinder") }
            Text("History").tabItem { Label("History", systemImage: "clock.arrow.circlepath") }
            Text("Library").tabItem { Label("Library", systemImage: "books.vertical") }
            Text("Settings").tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(Theme.accent)
        .environment(dependencies)
        .errorAlert($dependencies.startupError)
    }
}
