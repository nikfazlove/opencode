import Foundation
import SwiftData

@Model
final class Book {
    var title: String
    var author: String?
    var totalPages: Int?
    var currentPage: Int
    var goalMinutesPerDay: Int

    init(title: String,
         author: String? = nil,
         totalPages: Int? = nil,
         currentPage: Int = 0,
         goalMinutesPerDay: Int = 60) {
        self.title = title
        self.author = author
        self.totalPages = totalPages
        self.currentPage = currentPage
        self.goalMinutesPerDay = goalMinutesPerDay
    }

    var progress: Double {
        guard let total = totalPages, total > 0 else { return 0 }
        return Double(currentPage) / Double(total)
    }
}
