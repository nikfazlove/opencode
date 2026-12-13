import Foundation
import SwiftData

@Model
final class ChatMessage {
    var role: String          // system / user / assistant / tool
    var content: String
    var toolCallsJSON: String?
    var actionSummary: String?
    var timestamp: Date

    init(role: String,
         content: String,
         toolCallsJSON: String? = nil,
         actionSummary: String? = nil,
         timestamp: Date = .now) {
        self.role = role
        self.content = content
        self.toolCallsJSON = toolCallsJSON
        self.actionSummary = actionSummary
        self.timestamp = timestamp
    }
}
