import Foundation

enum SkillInstaller {
    static func installCovenSkills(at projectRootURL: URL) throws {
        try installCovenContextSkill(at: projectRootURL, agentDir: ".claude/skills/coven-context")
        try installCovenContextSkill(at: projectRootURL, agentDir: ".codex/skills/coven-context")
        try installCovenContextSkill(at: projectRootURL, agentDir: ".gemini/skills/coven-context")
    }

    private static func installCovenContextSkill(at projectRootURL: URL, agentDir: String) throws {
        let dir = projectRootURL.appendingPathComponent(agentDir, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let skillURL = dir.appendingPathComponent("SKILL.md")
        try covenContextSkillContent.write(to: skillURL, atomically: true, encoding: .utf8)
    }

    static func installThirdPartySkill(name: String, package: String, at projectRootURL: URL) async -> Bool {
        let dest = projectRootURL.appendingPathComponent(".claude/skills/\(name)", isDirectory: true)
        if FileManager.default.fileExists(atPath: dest.path) { return true }

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        proc.arguments = ["npx", "-y", "skills", "add", package, "--dest", dest.path]
        proc.currentDirectoryURL = projectRootURL
        proc.standardOutput = Pipe()
        proc.standardError = Pipe()
        do {
            try proc.run()
            proc.waitUntilExit()
            return proc.terminationStatus == 0
        } catch {
            return false
        }
    }

    static func preludeCommand(for kind: AgentKind) -> String {
        switch kind {
        case .claude:
            return "Read docs/PRD.md, docs/DESIGN.md, and the last 30 lines of docs/PROGRESS.md before responding to me.\n"
        case .codex, .gemini, .cursor:
            return "Read docs/PRD.md, docs/DESIGN.md, and the last 30 lines of docs/PROGRESS.md before responding to me.\n"
        }
    }

    private static let covenContextSkillContent = """
    ---
    name: coven-context
    description: Use when starting any task in this project. Loads project context (PRD, DESIGN, PROGRESS, DECISIONS) and the cross-agent inbox. Use proactively at session start.
    ---

    # Coven shared-context skill

    ## Always do at session start
    1. Read `docs/PRD.md` — full text, top to bottom
    2. Read `docs/DESIGN.md` — at minimum the top three sections
    3. Read the last 30 lines of `docs/PROGRESS.md` to understand recent state
    4. Read your own inbox at `.coven/inboxes/<agent-name>.jsonl` — these are messages from other agents in this project

    ## Always do at session end
    - Append a one-line entry to `docs/PROGRESS.md` summarizing what you did
    - If another agent should know about your changes, append a JSONL line to `.coven/inboxes/<their-agent-name>.jsonl`. Format: {"from": "<your name>", "ts": "<iso8601>", "subject": "...", "body": "..."}

    ## When uncertain about scope or design
    Don't make decisions yourself. Ask the user. Or write the question to `.coven/inboxes/user.jsonl`.
    """
}
