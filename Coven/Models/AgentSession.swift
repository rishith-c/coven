import Foundation
import SwiftData

@Model
final class AgentSession {
    @Attribute(.unique) var id: UUID
    var project: Project?

    private var agentKindRaw: String
    private var statusRaw: String

    var displayName: String
    var worktreePath: String
    var branchName: String
    var createdAt: Date
    var lastActiveAt: Date
    var sortIndex: Int
    var hasUnread: Bool

    var agentKind: AgentKind {
        get { AgentKind(rawValue: agentKindRaw) ?? .claude }
        set { agentKindRaw = newValue.rawValue }
    }

    var status: SessionStatus {
        get { SessionStatus(rawValue: statusRaw) ?? .idle }
        set { statusRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        project: Project? = nil,
        agentKind: AgentKind,
        displayName: String,
        worktreePath: String,
        branchName: String,
        createdAt: Date = .now,
        lastActiveAt: Date = .now,
        status: SessionStatus = .idle,
        sortIndex: Int = 0,
        hasUnread: Bool = false
    ) {
        self.id = id
        self.project = project
        self.agentKindRaw = agentKind.rawValue
        self.displayName = displayName
        self.worktreePath = worktreePath
        self.branchName = branchName
        self.createdAt = createdAt
        self.lastActiveAt = lastActiveAt
        self.statusRaw = status.rawValue
        self.sortIndex = sortIndex
        self.hasUnread = hasUnread
    }

    var worktreeURL: URL { URL(fileURLWithPath: worktreePath) }
}
