import Foundation

actor InboxBus {
    private let maxBodySize = 8192

    func send(message: InboxMessage, projectRootPath: String) async throws {
        guard message.body.utf8.count <= maxBodySize else {
            throw InboxError.bodyTooLarge
        }

        let inboxDir = URL(fileURLWithPath: projectRootPath)
            .appendingPathComponent(".coven/inboxes", isDirectory: true)
        try FileManager.default.createDirectory(at: inboxDir, withIntermediateDirectories: true)

        let file = inboxDir.appendingPathComponent("\(message.to).jsonl")
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let data = try encoder.encode(message)
        guard var line = String(data: data, encoding: .utf8) else {
            throw InboxError.encodingFailed
        }
        line += "\n"

        if !FileManager.default.fileExists(atPath: file.path) {
            FileManager.default.createFile(atPath: file.path, contents: nil)
        }

        let handle = try FileHandle(forWritingTo: file)
        defer { try? handle.close() }
        handle.seekToEndOfFile()
        if let lineData = line.data(using: .utf8) {
            handle.write(lineData)
        }
    }

    func unread(sessionSlug: String, projectRootPath: String, readIDs: Set<String>) -> [InboxMessage] {
        let all = readInbox(slug: sessionSlug, projectRootPath: projectRootPath)
            + readInbox(slug: "broadcast", projectRootPath: projectRootPath)
        return all.filter { !readIDs.contains($0.id) }
    }

    func readInbox(slug: String, projectRootPath: String) -> [InboxMessage] {
        let file = URL(fileURLWithPath: projectRootPath)
            .appendingPathComponent(".coven/inboxes/\(slug).jsonl")
        guard let content = try? String(contentsOf: file, encoding: .utf8) else { return [] }

        let decoder = JSONDecoder()
        return content.split(separator: "\n").compactMap { line in
            guard let data = line.data(using: .utf8) else { return nil }
            return try? decoder.decode(InboxMessage.self, from: data)
        }
    }

    func userMessages(projectRootPath: String) -> [InboxMessage] {
        readInbox(slug: "user", projectRootPath: projectRootPath)
    }

    func allMessages(projectRootPath: String) -> [InboxMessage] {
        let inboxDir = URL(fileURLWithPath: projectRootPath)
            .appendingPathComponent(".coven/inboxes", isDirectory: true)
        guard let files = try? FileManager.default.contentsOfDirectory(at: inboxDir, includingPropertiesForKeys: nil) else {
            return []
        }
        var all: [InboxMessage] = []
        for file in files where file.pathExtension == "jsonl" {
            let slug = file.deletingPathExtension().lastPathComponent
            all.append(contentsOf: readInbox(slug: slug, projectRootPath: projectRootPath))
        }
        return all.sorted { $0.ts > $1.ts }
    }
}

// MARK: - Errors

enum InboxError: LocalizedError {
    case bodyTooLarge
    case encodingFailed

    var errorDescription: String? {
        switch self {
        case .bodyTooLarge: return "Message body exceeds 8 KB limit."
        case .encodingFailed: return "Failed to encode message."
        }
    }
}
