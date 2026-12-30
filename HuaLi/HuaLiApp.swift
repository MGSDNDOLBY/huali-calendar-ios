import SwiftUI

@main
struct HuaLiApp: App {
    @StateObject private var state = AppState()
    @StateObject private var settings = SettingsStore()
    @StateObject private var eventStore = EventStore()
    @StateObject private var festivalStore = FestivalStore()

    init() {
        NotificationManager.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(state)
                .environmentObject(settings)
                .environmentObject(eventStore)
                .environmentObject(festivalStore)
        }
    }
}
