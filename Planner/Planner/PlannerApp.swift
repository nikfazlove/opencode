import SwiftUI
import SwiftData
import UserNotifications

@main
struct PlannerApp: App {
    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
        }
        .modelContainer(for: [
            Category.self,
            EventItem.self,
            TaskItem.self,
            Routine.self,
            Book.self,
            AgentMemory.self,
            ChatMessage.self
        ])
    }
}
