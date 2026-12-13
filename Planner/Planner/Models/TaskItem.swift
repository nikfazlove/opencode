import Foundation
import SwiftData

@Model
final class TaskItem {
    var title: String
    var note: String?
    var category: Category?
    var dueDate: Date?
    var effortRaw: String
    var typeRaw: String
    var priorityRaw: String
    var statusRaw: String
    var event: EventItem?
    var createdAt: Date

    init(title: String,
         note: String? = nil,
         category: Category? = nil,
         dueDate: Date? = nil,
         effort: Effort = .medium,
         type: TaskType = .focus,
         priority: Priority = .medium,
         status: TaskStatus = .inbox) {
        self.title = title
        self.note = note
        self.category = category
        self.dueDate = dueDate
        self.effortRaw = effort.rawValue
        self.typeRaw = type.rawValue
        self.priorityRaw = priority.rawValue
        self.statusRaw = status.rawValue
        self.createdAt = .now
    }

    var effort: Effort { Effort(rawValue: effortRaw) ?? .medium }
    var type: TaskType { TaskType(rawValue: typeRaw) ?? .focus }
    var priority: Priority { Priority(rawValue: priorityRaw) ?? .medium }
    var status: TaskStatus {
        get { TaskStatus(rawValue: statusRaw) ?? .inbox }
        set { statusRaw = newValue.rawValue }
    }
}
