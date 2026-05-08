import Foundation

actor WorktreeManager {
    private static let basePath: URL = {
        let url = URL.applicationSupportDirectory
            .appendingPathComponent("Coven", isDirectory: true)
            .appendingPathComponent("Worktrees", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    func worktreePath(sessionID: UUID, projectID: UUID) -> URL {
        Self.basePath
            .appendingPathComponent(projectID.uuidString, isDirectory: true)
            .appendingPathComponent(sessionID.uuidString, isDirectory: true)
    }

    func branchName(sessionID: UUID) -> String {
        "coven/\(sessionID.uuidString.prefix(8))"
    }

    // MARK: - Create

    func createWorktree(sessionID: UUID, projectID: UUID, projectRootURL: URL, from ref: String = "HEAD") async throws -> URL {
        let path = worktreePath(sessionID: sessionID, projectID: projectID)
        let branch = branchName(sessionID: sessionID)

        try FileManager.default.createDirectory(
            at: path.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        try runGit(
            in: projectRootURL,
            args: ["worktree", "add", "-b", branch, path.path, ref]
        )

        let transcriptDir = path
            .appendingPathComponent(".coven", isDirectory: true)
            .appendingPathComponent("sessions", isDirectory: true)
            .appendingPathComponent(sessionID.uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: transcriptDir, withIntermediateDirectories: true)

        return path
    }

    // MARK: - Remove

    func removeWorktree(sessionID: UUID, projectID: UUID, projectRootURL: URL) async throws {
        let path = worktreePath(sessionID: sessionID, projectID: projectID)
        guard FileManager.default.fileExists(atPath: path.path) else { return }

        let hasChanges = try hasUncommittedChanges(at: path)
        if hasChanges {
            throw WorktreeError.uncommittedChanges(path: path.path)
        }

        try runGit(in: projectRootURL, args: ["worktree", "remove", path.path])

        let branch = branchName(sessionID: sessionID)
        _ = try? runGit(in: projectRootURL, args: ["branch", "-d", branch])
    }

    // MARK: - List orphans

    func listOrphans(projectRootURL: URL, knownSessionIDs: Set<UUID>) -> [URL] {
        guard let output = try? runGitOutput(in: projectRootURL, args: ["worktree", "list", "--porcelain"]) else {
            return []
        }
        var orphans: [URL] = []
        for line in output.split(separator: "\n") {
            guard line.hasPrefix("worktree ") else { continue }
            let path = String(line.dropFirst("worktree ".count))
            let url = URL(fileURLWithPath: path)
            if url.path.contains("/Coven/Worktrees/") {
                let sessionID = url.lastPathComponent
                if let uuid = UUID(uuidString: sessionID), !knownSessionIDs.contains(uuid) {
                    orphans.append(url)
                }
            }
        }
        return orphans
    }

    // MARK: - Branches

    func listBranches(projectRootURL: URL) -> [String] {
        guard let output = try? runGitOutput(in: projectRootURL, args: ["branch", "--format=%(refname:short)"]) else {
            return []
        }
        return output.split(separator: "\n").map(String.init).filter { !$0.isEmpty }
    }

    func currentCommit(at worktreeURL: URL) -> String? {
        try? runGitOutput(in: worktreeURL, args: ["rev-parse", "HEAD"]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Diff

    func diff(sessionID: UUID, projectID: UUID, projectRootURL: URL) async throws -> String {
        let path = worktreePath(sessionID: sessionID, projectID: projectID)
        return try runGitOutput(in: path, args: ["diff", "HEAD"])
    }

    // MARK: - Merge

    func mergeToMain(sessionID: UUID, projectRootURL: URL, message: String) async throws {
        let branch = branchName(sessionID: sessionID)
        try runGit(in: projectRootURL, args: ["merge", "--ff-only", branch, "-m", message])
    }

    // MARK: - Helpers

    private func hasUncommittedChanges(at worktreeURL: URL) throws -> Bool {
        let output = try runGitOutput(in: worktreeURL, args: ["status", "--porcelain"])
        return !output.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    @discardableResult
    private func runGit(in directory: URL, args: [String]) throws -> Int32 {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        proc.arguments = ["git"] + args
        proc.currentDirectoryURL = directory
        proc.standardOutput = Pipe()
        proc.standardError = Pipe()
        try proc.run()
        proc.waitUntilExit()
        if proc.terminationStatus != 0 {
            let stderrData = (proc.standardError as? Pipe)?.fileHandleForReading.readDataToEndOfFile() ?? Data()
            let stderrStr = String(data: stderrData, encoding: .utf8) ?? ""
            throw WorktreeError.gitFailed(status: proc.terminationStatus, message: stderrStr)
        }
        return proc.terminationStatus
    }

    private func runGitOutput(in directory: URL, args: [String]) throws -> String {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        proc.arguments = ["git"] + args
        proc.currentDirectoryURL = directory
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = Pipe()
        try proc.run()
        proc.waitUntilExit()
        if proc.terminationStatus != 0 {
            let stderrData = (proc.standardError as? Pipe)?.fileHandleForReading.readDataToEndOfFile() ?? Data()
            throw WorktreeError.gitFailed(status: proc.terminationStatus, message: String(data: stderrData, encoding: .utf8) ?? "")
        }
        return String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    }
}

// MARK: - Errors

enum WorktreeError: LocalizedError {
    case uncommittedChanges(path: String)
    case gitFailed(status: Int32, message: String)

    var errorDescription: String? {
        switch self {
        case .uncommittedChanges(let path):
            return "Worktree at \(path) has uncommitted changes. Commit or discard them first."
        case .gitFailed(let status, let message):
            return "git exited with status \(status): \(message)"
        }
    }
}
