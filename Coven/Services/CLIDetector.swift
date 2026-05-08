import Foundation

struct DetectedCLI: Sendable {
    let kind: AgentKind
    let path: String
    let version: String?
}

@MainActor
enum CLIDetector {
    private static var cache: [AgentKind: DetectedCLI?] = [:]
    private static var cacheTime: Date = .distantPast

    static func detectAll() async -> [AgentKind: DetectedCLI?] {
        if Date.now.timeIntervalSince(cacheTime) < 60 { return cache }
        var results: [AgentKind: DetectedCLI?] = [:]
        for kind in AgentKind.allCases {
            results[kind] = await detect(kind)
        }
        cache = results
        cacheTime = .now
        return results
    }

    static func detect(_ kind: AgentKind) async -> DetectedCLI? {
        guard let path = resolvePath(for: kind) else { return nil }
        let version = await captureVersion(at: path)
        return DetectedCLI(kind: kind, path: path, version: version)
    }

    static func invalidateCache() { cacheTime = .distantPast }

    // MARK: - Path resolution

    nonisolated private static func resolvePath(for kind: AgentKind) -> String? {
        let home = NSHomeDirectory()
        let candidates: [String]
        switch kind {
        case .claude:
            candidates = [
                "\(home)/.claude/bin/claude",
                "\(home)/.local/bin/claude",
                "/usr/local/bin/claude",
                "/opt/homebrew/bin/claude",
            ]
        case .codex:
            candidates = [
                "\(home)/.local/bin/codex",
                "/usr/local/bin/codex",
                "/opt/homebrew/bin/codex",
            ]
        case .gemini:
            candidates = [
                "\(home)/.local/bin/gemini",
                "/usr/local/bin/gemini",
                "/opt/homebrew/bin/gemini",
            ]
        case .cursor:
            candidates = [
                "/usr/local/bin/cursor-agent",
                "/opt/homebrew/bin/cursor-agent",
                "\(home)/.local/bin/cursor-agent",
            ]
        }

        for path in candidates {
            if FileManager.default.isExecutableFile(atPath: path) { return path }
        }

        return shellWhich(kind.binaryName)
    }

    nonisolated private static func shellWhich(_ binary: String) -> String? {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/zsh")
        proc.arguments = ["-l", "-c", "which \(binary) 2>/dev/null"]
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

    // MARK: - Version capture

    nonisolated private static func captureVersion(at path: String) async -> String? {
        let pathCopy = path
        return await withCheckedContinuation { continuation in
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: pathCopy)
            proc.arguments = ["--version"]
            let pipe = Pipe()
            proc.standardOutput = pipe
            proc.standardError = Pipe()

            let resumed = UnsafeMutablePointer<Bool>.allocate(capacity: 1)
            resumed.initialize(to: false)

            func resumeOnce(_ value: String?) {
                if !resumed.pointee {
                    resumed.pointee = true
                    continuation.resume(returning: value)
                }
            }

            let timer = DispatchSource.makeTimerSource()
            timer.schedule(deadline: .now() + 2)
            timer.setEventHandler {
                proc.terminate()
                resumeOnce(nil)
            }
            timer.resume()

            do {
                try proc.run()
                proc.waitUntilExit()
            } catch {
                timer.cancel()
                resumeOnce(nil)
                resumed.deallocate()
                return
            }
            timer.cancel()

            guard proc.terminationStatus == 0 else {
                resumeOnce(nil)
                resumed.deallocate()
                return
            }
            let output = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            resumeOnce(output)
            resumed.deallocate()
        }
    }
}
