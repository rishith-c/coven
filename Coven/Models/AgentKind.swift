import Foundation

/// The CLI agents Coven can spawn. Per `docs/PRD.md` v1 supports
/// Claude Code, Codex, Gemini, and Cursor's CLI agent.
enum AgentKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case claude
    case codex
    case gemini
    case cursor

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .claude: return "Claude Code"
        case .codex:  return "Codex"
        case .gemini: return "Gemini"
        case .cursor: return "Cursor"
        }
    }

    /// The shell command Coven spawns for this agent.
    var binaryName: String {
        switch self {
        case .claude: return "claude"
        case .codex:  return "codex"
        case .gemini: return "gemini"
        case .cursor: return "cursor-agent"
        }
    }

    /// Where this agent's auth credentials typically live (used during onboarding detection).
    var detectionPath: String {
        switch self {
        case .claude: return "~/.claude/.credentials.json"
        case .codex:  return "~/.codex/auth.json"
        case .gemini: return "~/.gemini/auth.json"
        case .cursor: return "~/.cursor/auth.json"
        }
    }

    /// The rules-file Coven generates at the project root for this agent.
    var rulesFileRelativePath: String {
        switch self {
        case .claude: return "CLAUDE.md"
        case .codex:  return "AGENTS.md"
        case .gemini: return "GEMINI.md"
        case .cursor: return ".cursor/rules/coven.md"
        }
    }
}
