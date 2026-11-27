import SwiftUI

@main
struct BackAlignApp: App {
    @StateObject private var dataStore = DataStore()
    @StateObject private var reminderManager = ReminderManager()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(dataStore)
                .environmentObject(reminderManager)
                .tint(Color("AccentColor"))
        }
    }
}
