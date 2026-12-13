import SwiftUI
import SwiftData

@main
struct PlannerApp: App {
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
