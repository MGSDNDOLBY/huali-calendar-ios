import SwiftUI

@main
struct HuaLiApp: App {
    @StateObject private var state = AppState()
    @StateObject private var settings = SettingsStore()
    @StateObject private var eventStore = EventStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(state)
                .environmentObject(settings)
                .environmentObject(eventStore)
        }
    }
}
