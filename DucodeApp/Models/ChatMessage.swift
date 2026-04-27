import Foundation
import SwiftData

enum ChatRole: String, Codable {
    case user
    case assistant
    case system
}

@Model
final class ChatMessage {
    var id: UUID
    var roleRaw: String
    var content: String
    var timestamp: Date

    var role: ChatRole {
        ChatRole(rawValue: roleRaw) ?? .user
    }

    init(role: ChatRole, content: String, timestamp: Date = Date()) {
        self.id = UUID()
        self.roleRaw = role.rawValue
        self.content = content
        self.timestamp = timestamp
    }
}
