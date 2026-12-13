import Foundation
import SwiftData

@Model
final class AgentMemory {
    var rule: String
    var createdAt: Date

    init(rule: String, createdAt: Date = .now) {
        self.rule = rule
        self.createdAt = createdAt
    }
}
