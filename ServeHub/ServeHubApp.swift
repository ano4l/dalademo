import SwiftUI

@main
struct ServeHubApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            Group {
                if !appState.hasCompletedOnboarding {
                    OnboardingView()
                } else if appState.isAuthenticated {
                    ContentView()
                } else {
                    RegisterView()
                }
            }
            .environmentObject(appState)
            .animation(.easeInOut(duration: 0.4), value: appState.isAuthenticated)
        }
    }
}
