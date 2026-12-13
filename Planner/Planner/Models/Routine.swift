import Foundation
import SwiftData

@Model
final class Routine {
    var title: String
    var category: Category?
    var durationMinutes: Int
    /// Формат: "weekly:1,3" — дни недели (1 = понедельник … 7 = воскресенье)
    var recurrence: String
    /// Гибкое окно в минутах от полуночи (например 18:00 = 1080)
    var windowStartMinutes: Int
    var windowEndMinutes: Int
    var isEnabled: Bool

    init(title: String,
         category: Category? = nil,
         durationMinutes: Int = 60,
         recurrence: String = "weekly:1,3",
         windowStartMinutes: Int = 1080,
         windowEndMinutes: Int = 1320,
         isEnabled: Bool = true) {
        self.title = title
        self.category = category
        self.durationMinutes = durationMinutes
        self.recurrence = recurrence
        self.windowStartMinutes = windowStartMinutes
        self.windowEndMinutes = windowEndMinutes
        self.isEnabled = isEnabled
    }
}
