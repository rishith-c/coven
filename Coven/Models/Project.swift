import Foundation
import SwiftData

@Model
final class Project {
    @Attribute(.unique) var id: UUID
    var name: String
    var rootPath: String
    var covenPath: String
    var createdAt: Date
    var lastOpenedAt: Date
    var pinned: Bool
    var sortIndex: Int
    var unreadCount: Int

    @Relationship(deleteRule: .cascade, inverse: \AgentSession.project)
    var sessions: [AgentSession] = []

    init(
        id: UUID = UUID(),
        name: String,
        rootPath: String,
        covenPath: String,
        createdAt: Date = .now,
        lastOpenedAt: Date = .now,
        pinned: Bool = false,
        sortIndex: Int = 0,
        unreadCount: Int = 0
    ) {
        self.id = id
        self.name = name
        self.rootPath = rootPath
        self.covenPath = covenPath
        self.createdAt = createdAt
        self.lastOpenedAt = lastOpenedAt
        self.pinned = pinned
        self.sortIndex = sortIndex
        self.unreadCount = unreadCount
    }

    var rootURL: URL { URL(fileURLWithPath: rootPath) }
    var covenURL: URL { URL(fileURLWithPath: covenPath) }
}
