import Foundation
import SwiftData
import AppKit

@MainActor
@Observable
final class ProjectStore {
    var isAddingProject: Bool = false
    var lastError: String? = nil

    /// Open a folder picker, validate, bootstrap `.coven/`, and insert into SwiftData.
    func pickAndAddProject(context: ModelContext) async {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.title = "Add Coven project"
        panel.message = "Choose a folder. Coven will create a `.coven/` directory inside it."
        panel.prompt = "Add"

        guard panel.runModal() == .OK, let url = panel.url else { return }
        await addProject(at: url, context: context)
    }

    func addProject(at url: URL, context: ModelContext) async {
        if !FileManager.default.fileExists(atPath: url.path) {
            lastError = "Folder does not exist."
            return
        }

        // Git repo check / offer to init
        if !Self.isGitRepo(at: url) {
            let alert = NSAlert()
            alert.messageText = "Not a git repository"
            alert.informativeText = "Coven manages agent sessions through git worktrees. Initialize a git repo in “\(url.lastPathComponent)”?"
            alert.alertStyle = .informational
            alert.addButton(withTitle: "Initialize")
            alert.addButton(withTitle: "Cancel")
            guard alert.runModal() == .alertFirstButtonReturn else { return }
            do {
                try Self.gitInit(at: url)
            } catch {
                lastError = "git init failed: \(error.localizedDescription)"
                return
            }
        }

        // Re-add path: existing project with this rootPath
        if let existing = Self.fetchProject(rootPath: url.path, in: context) {
            existing.lastOpenedAt = .now
            try? context.save()
            return
        }

        isAddingProject = true
        defer { isAddingProject = false }

        do {
            let project = try Self.bootstrap(at: url)
            context.insert(project)
            try context.save()
        } catch {
            lastError = error.localizedDescription
        }
    }

    func remove(_ project: Project, context: ModelContext) {
        // Per spec: removes from Coven only, leaves disk untouched.
        context.delete(project)
        try? context.save()
    }

    func togglePin(_ project: Project, context: ModelContext) {
        project.pinned.toggle()
        try? context.save()
    }

    func touchOpened(_ project: Project, context: ModelContext) {
        project.lastOpenedAt = .now
        try? context.save()
    }

    func rename(_ project: Project, to newName: String, context: ModelContext) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        project.name = trimmed
        try? context.save()
    }

    func revealInFinder(_ project: Project) {
        NSWorkspace.shared.activateFileViewerSelecting([project.rootURL])
    }

    // MARK: - Bootstrap

    private static func bootstrap(at rootURL: URL) throws -> Project {
        let fm = FileManager.default
        let covenURL = rootURL.appendingPathComponent(".coven", isDirectory: true)
        let docsURL = rootURL.appendingPathComponent("docs", isDirectory: true)

        try fm.createDirectory(at: covenURL, withIntermediateDirectories: true)
        try fm.createDirectory(at: covenURL.appendingPathComponent("inboxes", isDirectory: true), withIntermediateDirectories: true)
        try fm.createDirectory(at: covenURL.appendingPathComponent("sessions", isDirectory: true), withIntermediateDirectories: true)
        try fm.createDirectory(at: docsURL, withIntermediateDirectories: true)

        let projectId = UUID()
        let settingsURL = covenURL.appendingPathComponent("settings.json")
        if !fm.fileExists(atPath: settingsURL.path) {
            let formatter = ISO8601DateFormatter()
            let settings: [String: Any] = [
                "projectId": projectId.uuidString,
                "createdAt": formatter.string(from: .now),
                "agents": []
            ]
            let data = try JSONSerialization.data(withJSONObject: settings, options: [.prettyPrinted, .sortedKeys])
            try data.write(to: settingsURL, options: .atomic)
        }

        let prdURL = docsURL.appendingPathComponent("PRD.md")
        if !fm.fileExists(atPath: prdURL.path) {
            let body = Self.prdTemplate(name: rootURL.lastPathComponent)
            try body.write(to: prdURL, atomically: true, encoding: .utf8)
        }

        let designURL = docsURL.appendingPathComponent("DESIGN.md")
        if !fm.fileExists(atPath: designURL.path) {
            let body = Self.designTemplate(name: rootURL.lastPathComponent)
            try body.write(to: designURL, atomically: true, encoding: .utf8)
        }

        Self.appendGitignoreLine(".coven/", at: rootURL)

        try? ConventionsRenderer.syncConventions(at: rootURL)
        try? SkillInstaller.installCovenSkills(at: rootURL)

        return Project(
            id: projectId,
            name: rootURL.lastPathComponent,
            rootPath: rootURL.path,
            covenPath: covenURL.path
        )
    }

    // MARK: - Helpers

    private static func isGitRepo(at url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.appendingPathComponent(".git").path)
    }

    private static func gitInit(at url: URL) throws {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        proc.arguments = ["git", "init", "-q"]
        proc.currentDirectoryURL = url
        proc.standardOutput = Pipe()
        proc.standardError = Pipe()
        try proc.run()
        proc.waitUntilExit()
        if proc.terminationStatus != 0 {
            throw NSError(domain: "Coven.gitInit", code: Int(proc.terminationStatus))
        }
    }

    private static func appendGitignoreLine(_ line: String, at rootURL: URL) {
        let url = rootURL.appendingPathComponent(".gitignore")
        let existing = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        let trimmedTarget = line.trimmingCharacters(in: .whitespaces)
        let alreadyPresent = existing
            .split(separator: "\n", omittingEmptySubsequences: true)
            .contains { $0.trimmingCharacters(in: .whitespaces) == trimmedTarget }
        if alreadyPresent { return }
        let needsLeadingNewline = !existing.isEmpty && !existing.hasSuffix("\n")
        let appended = existing + (needsLeadingNewline ? "\n" : "") + line + "\n"
        try? appended.write(to: url, atomically: true, encoding: .utf8)
    }

    private static func fetchProject(rootPath: String, in context: ModelContext) -> Project? {
        let predicate = #Predicate<Project> { $0.rootPath == rootPath }
        let descriptor = FetchDescriptor<Project>(predicate: predicate)
        return (try? context.fetch(descriptor))?.first
    }

    // MARK: - Templates

    private static func prdTemplate(name: String) -> String {
        """
        # \(name) — Product Requirements Document

        ## 1. What it is
        [TODO]

        ## 2. Who it's for
        [TODO]

        ## 3. The core problems it solves
        1. [TODO]
        2. [TODO]
        3. [TODO]

        ## 4. Non-goals
        - [TODO]

        ## 5. The core mental model
        [TODO]

        ## 6. v1 feature list
        F1. [TODO]

        ## 7. Tech stack
        - [TODO]

        ## 8. File / folder conventions
        [TODO]

        ## 9. Visual language
        [TODO]

        ## 10. Out of scope for v1, planned for v2
        - [TODO]
        """
    }

    private static func designTemplate(name: String) -> String {
        """
        # \(name) — Design Language

        ## Source of inspiration
        [TODO]

        ## Mental model
        [TODO]

        ## Color tokens
        [TODO]

        ## Typography
        [TODO]

        ## Materials
        [TODO]

        ## Motion
        [TODO]

        ## Spacing scale
        [TODO]

        ## Corner radius scale
        [TODO]

        ## Anti-patterns
        [TODO]
        """
    }
}
