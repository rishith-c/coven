import Foundation

@MainActor
final class ClaudeDocAgent {
    enum DocKind: String, CaseIterable, Identifiable {
        case prd, design
        var id: String { rawValue }

        var fileName: String {
            switch self {
            case .prd: "PRD.md"
            case .design: "DESIGN.md"
            }
        }

        var displayName: String {
            switch self {
            case .prd: "PRD"
            case .design: "Design"
            }
        }
    }

    struct StreamEvent: Sendable {
        enum Kind: Sendable { case assistantText, toolUse, done, error }
        let kind: Kind
        let payload: String
    }

    private let processRef = ProcessHolder()

    // MARK: - Detection

    nonisolated static func claudePath() -> String? {
        let home = NSHomeDirectory()
        let candidates = [
            "\(home)/.claude/bin/claude",
            "/usr/local/bin/claude",
            "\(home)/.local/bin/claude",
            "/opt/homebrew/bin/claude",
        ]
        for path in candidates {
            if FileManager.default.isExecutableFile(atPath: path) { return path }
        }
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/zsh")
        proc.arguments = ["-l", "-c", "which claude 2>/dev/null"]
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = Pipe()
        do {
            try proc.run()
            proc.waitUntilExit()
        } catch { return nil }
        guard proc.terminationStatus == 0 else { return nil }
        guard let output = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines), !output.isEmpty else { return nil }
        return output
    }

    // MARK: - Send

    func send(prompt: String, docKind: DocKind, projectRootPath: String) -> AsyncStream<StreamEvent> {
        cancel()

        guard let claudeExe = Self.claudePath() else {
            return AsyncStream {
                $0.yield(StreamEvent(kind: .error, payload: "Claude Code not found on PATH"))
                $0.finish()
            }
        }

        let systemPrefix = """
            You are a focused doc editor for the Coven project at \(projectRootPath). \
            You edit ONE file: docs/\(docKind.fileName). \
            You do NOT edit any other file. You do NOT run commands. You do NOT spawn subagents. \
            Read the current contents of the doc, understand the user's request, \
            and apply minimal targeted edits using the Edit tool. \
            When done, summarize what changed in 1-2 sentences. That is your final message.
            """
        let fullPrompt = systemPrefix + "\n\n---\n\nUser request: " + prompt

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: claudeExe)
        proc.arguments = [
            "-p",
            "--output-format", "stream-json",
            "--allowed-tools", "Read,Edit,Write",
            fullPrompt,
        ]
        proc.currentDirectoryURL = URL(fileURLWithPath: projectRootPath)

        var env = ProcessInfo.processInfo.environment
        let home = NSHomeDirectory()
        let extra = ["/usr/local/bin", "/opt/homebrew/bin", "\(home)/.local/bin"]
            .joined(separator: ":")
        env["PATH"] = extra + ":" + (env["PATH"] ?? "/usr/bin:/bin")
        proc.environment = env

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        proc.standardOutput = stdoutPipe
        proc.standardError = stderrPipe

        processRef.process = proc

        do {
            try proc.run()
        } catch {
            processRef.process = nil
            return AsyncStream {
                $0.yield(StreamEvent(kind: .error, payload: "Failed to launch claude: \(error.localizedDescription)"))
                $0.finish()
            }
        }

        let stdoutHandle = stdoutPipe.fileHandleForReading
        let stderrHandle = stderrPipe.fileHandleForReading
        let ref = processRef

        return AsyncStream { continuation in
            Task.detached {
                var seenTools = Set<String>()
                do {
                    for try await line in stdoutHandle.bytes.lines {
                        if Task.isCancelled { break }
                        for event in Self.parseStreamLine(line) {
                            if case .toolUse = event.kind {
                                guard seenTools.insert(event.payload).inserted else { continue }
                            }
                            continuation.yield(event)
                        }
                    }
                } catch {
                    if !Task.isCancelled {
                        continuation.yield(StreamEvent(kind: .error, payload: error.localizedDescription))
                    }
                }

                if let stderr = String(data: stderrHandle.readDataToEndOfFile(), encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines), !stderr.isEmpty {
                    continuation.yield(StreamEvent(kind: .error, payload: stderr))
                }

                continuation.yield(StreamEvent(kind: .done, payload: ""))
                continuation.finish()
                await MainActor.run { ref.process = nil }
            }

            continuation.onTermination = { @Sendable _ in
                ref.terminate()
            }
        }
    }

    func cancel() {
        processRef.terminate()
    }

    // MARK: - JSON parsing

    nonisolated private static func parseStreamLine(_ line: String) -> [StreamEvent] {
        guard let data = line.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = json["type"] as? String else { return [] }

        switch type {
        case "assistant":
            var events: [StreamEvent] = []
            if let message = json["message"] as? [String: Any],
               let content = message["content"] as? [[String: Any]] {
                let text = content.compactMap { block -> String? in
                    guard block["type"] as? String == "text" else { return nil }
                    return block["text"] as? String
                }.joined()
                if !text.isEmpty { events.append(StreamEvent(kind: .assistantText, payload: text)) }
                for block in content where block["type"] as? String == "tool_use" {
                    events.append(StreamEvent(kind: .toolUse, payload: block["name"] as? String ?? "tool"))
                }
            }
            return events

        case "content_block_delta":
            if let delta = json["delta"] as? [String: Any],
               delta["type"] as? String == "text_delta",
               let text = delta["text"] as? String {
                return [StreamEvent(kind: .assistantText, payload: text)]
            }
            return []

        case "content_block_start":
            if let block = json["content_block"] as? [String: Any],
               block["type"] as? String == "tool_use",
               let name = block["name"] as? String {
                return [StreamEvent(kind: .toolUse, payload: name)]
            }
            return []

        case "result":
            return [StreamEvent(kind: .done, payload: json["result"] as? String ?? "")]

        default:
            return []
        }
    }
}

// MARK: - Process holder (Sendable wrapper for cross-isolation access)

private final class ProcessHolder: @unchecked Sendable {
    private let lock = NSLock()
    private var _process: Process?

    var process: Process? {
        get { lock.lock(); defer { lock.unlock() }; return _process }
        set { lock.lock(); _process = newValue; lock.unlock() }
    }

    func terminate() {
        lock.lock()
        let proc = _process
        _process = nil
        lock.unlock()
        proc?.terminate()
    }
}
