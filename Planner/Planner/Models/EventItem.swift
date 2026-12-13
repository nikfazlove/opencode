import Foundation
import SwiftData

@Model
final class EventItem {
    var title: String
    var startDate: Date
    var endDate: Date
    var category: Category?
    var sourceRaw: String
    var note: String?
    var createdAt: Date

    init(title: String,
         startDate: Date,
         endDate: Date,
         category: Category? = nil,
         source: EventSource = .manual,
         note: String? = nil) {
        self.title = title
        self.startDate = startDate
        self.endDate = endDate
        self.category = category
        self.sourceRaw = source.rawValue
        self.note = note
        self.createdAt = .now
    }

    var source: EventSource { EventSource(rawValue: sourceRaw) ?? .manual }

    var durationMinutes: Int {
        max(Int(endDate.timeIntervalSince(startDate) / 60), 1)
    }
}
