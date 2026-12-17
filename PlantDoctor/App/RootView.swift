import SwiftUI

struct RootView: View {
    @Bindable var dependencies: AppDependencies

    @AppStorage(AppSettings.languageKey) private var language = AppLanguage.system
    @AppStorage(AppSettings.onboardingKey) private var hasSeenOnboarding = false
    @State private var isSplashVisible = true
    @State private var isOnboarding = false
    @State private var selectedTab = Tab.scan

    private enum Tab { case scan, history, library, settings }

    var body: some View {
        ZStack {
            tabs
                // UIKit keeps old bar titles after a language change, so rebuild the tabs. The selection survives.
                .id(language)
            if isSplashVisible { SplashView().transition(.opacity).zIndex(1) }
        }
        .fullScreenCover(isPresented: $isOnboarding) {
            OnboardingView {
                hasSeenOnboarding = true
                isOnboarding = false
            }
        }
        .tint(Theme.accent)
        .environment(dependencies)
        .appLanguage(language)
        .errorAlert($dependencies.startupError)
        .task {
            try? await Task.sleep(for: .seconds(1.3))
            withAnimation(.easeOut(duration: 0.35)) { isSplashVisible = false }
            isOnboarding = !hasSeenOnboarding
        }
    }

    private var tabs: some View {
        TabView(selection: $selectedTab) {
            ScanHomeView(model: dependencies.scan)
                .tabItem { Label("Scan", systemImage: "camera.viewfinder") }
                .tag(Tab.scan)
            history
                .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }
                .tag(Tab.history)
            LibraryView()
                .tabItem { Label("Library", systemImage: "books.vertical") }
                .tag(Tab.library)
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(Tab.settings)
        }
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
