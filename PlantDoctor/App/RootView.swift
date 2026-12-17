import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            Text("Scan").tabItem { Label("Scan", systemImage: "camera.viewfinder") }
            Text("History").tabItem { Label("History", systemImage: "clock.arrow.circlepath") }
            Text("Library").tabItem { Label("Library", systemImage: "books.vertical") }
            Text("Settings").tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(Theme.accent)
    }
}
