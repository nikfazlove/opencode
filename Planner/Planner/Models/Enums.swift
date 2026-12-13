import Foundation

enum Effort: String, CaseIterable, Codable, Identifiable {
    case small, medium, large
    var id: String { rawValue }
    var title: String {
        switch self {
        case .small: return "Мелкая"
        case .medium: return "Средняя"
        case .large: return "Крупная"
        }
    }
}

enum TaskType: String, CaseIterable, Codable, Identifiable {
    case focus, routine, call
    var id: String { rawValue }
    var title: String {
        switch self {
        case .focus: return "Фокус"
        case .routine: return "Рутина"
        case .call: return "Созвон"
        }
    }
}

enum Priority: String, CaseIterable, Codable, Identifiable {
    case low, medium, high
    var id: String { rawValue }
    var title: String {
        switch self {
        case .low: return "Низкий"
        case .medium: return "Средний"
        case .high: return "Высокий"
        }
    }
}

enum TaskStatus: String, CaseIterable, Codable, Identifiable {
    case inbox, scheduled, done
    var id: String { rawValue }
    var title: String {
        switch self {
        case .inbox: return "Входящие"
        case .scheduled: return "В графике"
        case .done: return "Готово"
        }
    }
}

enum EventSource: String, Codable {
    case manual, agent
}
