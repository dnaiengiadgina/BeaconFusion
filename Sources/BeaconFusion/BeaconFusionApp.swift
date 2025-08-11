import SwiftUI

@main
struct BeaconFusionApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .onAppear {
                    appState.start()
                }
        }
    }
}
