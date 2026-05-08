import SwiftUI
import AppKit
import SwiftTerm

// MARK: - Subclass for transcript tee

class CovenTerminalView: LocalProcessTerminalView {
    var transcriptWriter: TranscriptWriter?
    var onStatusChange: ((SessionStatus) -> Void)?

    private var idleTimer: Timer?

    override func dataReceived(slice: ArraySlice<UInt8>) {
        transcriptWriter?.write(slice, direction: .stdout)
        super.dataReceived(slice: slice)
        notifyActivity()
    }

    override func send(source: TerminalView, data: ArraySlice<UInt8>) {
        transcriptWriter?.write(data, direction: .stdin)
        super.send(source: source, data: data)
    }

    override func processTerminated(_ source: LocalProcess, exitCode: Int32?) {
        transcriptWriter?.flush(direction: .stdout)
        idleTimer?.invalidate()
        idleTimer = nil
        let status: SessionStatus = (exitCode ?? 0) == 0 ? .archived : .error
        onStatusChange?(status)
        super.processTerminated(source, exitCode: exitCode)
    }

    override func removeFromSuperview() {
        idleTimer?.invalidate()
        idleTimer = nil
        super.removeFromSuperview()
    }

    private func notifyActivity() {
        onStatusChange?(.live)
        idleTimer?.invalidate()
        idleTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: false) { [weak self] _ in
            DispatchQueue.main.async { self?.onStatusChange?(.idle) }
        }
    }
}

// MARK: - Single-host AppKit view

class TerminalHostView: NSView {
    private var terminals: [UUID: CovenTerminalView] = [:]
    private var activeID: UUID?

    func terminal(for sessionID: UUID) -> CovenTerminalView? {
        terminals[sessionID]
    }

    func createTerminal(
        sessionID: UUID,
        cli: DetectedCLI,
        worktreePath: String,
        projectRootPath: String,
        transcriptWriter: TranscriptWriter?,
        onStatusChange: @escaping (SessionStatus) -> Void
    ) -> CovenTerminalView {
        if let existing = terminals[sessionID] { return existing }

        let tv = CovenTerminalView(frame: bounds)
        tv.transcriptWriter = transcriptWriter
        tv.onStatusChange = onStatusChange
        tv.autoresizingMask = [.width, .height]
        tv.isHidden = true

        addSubview(tv)
        terminals[sessionID] = tv

        var env = Terminal.getEnvironmentVariables(termName: "xterm-256color", trueColor: true)
        env.append("COVEN_PROJECT_PATH=\(projectRootPath)")
        env.append("COVEN_SESSION_ID=\(sessionID.uuidString)")

        // Inherit user's PATH
        if let userPath = ProcessInfo.processInfo.environment["PATH"] {
            let home = NSHomeDirectory()
            let extra = ["/usr/local/bin", "/opt/homebrew/bin", "\(home)/.local/bin"]
            let fullPath = (extra + [userPath]).joined(separator: ":")
            if let idx = env.firstIndex(where: { $0.hasPrefix("PATH=") }) {
                env[idx] = "PATH=\(fullPath)"
            } else {
                env.append("PATH=\(fullPath)")
            }
        }
        if let home = ProcessInfo.processInfo.environment["HOME"] {
            env.append("HOME=\(home)")
        }

        tv.startProcess(
            executable: cli.path,
            args: [],
            environment: env,
            currentDirectory: worktreePath
        )

        return tv
    }

    func showTerminal(for sessionID: UUID) {
        if activeID == sessionID { return }
        for (id, tv) in terminals {
            tv.isHidden = id != sessionID
        }
        activeID = sessionID
    }

    func terminateTerminal(for sessionID: UUID) {
        guard let tv = terminals.removeValue(forKey: sessionID) else { return }
        tv.terminate()
        tv.removeFromSuperview()
        if activeID == sessionID { activeID = nil }
    }

    func terminateAll() {
        for (_, tv) in terminals { tv.terminate() }
        terminals.removeAll()
        activeID = nil
    }

    override func layout() {
        super.layout()
        for (_, tv) in terminals {
            tv.frame = bounds
        }
    }
}

// MARK: - SwiftUI wrapper

struct AgentTerminalContainer: NSViewRepresentable {
    let sessionID: UUID
    let host: TerminalHostView

    func makeNSView(context: Context) -> TerminalHostView {
        host
    }

    func updateNSView(_ nsView: TerminalHostView, context: Context) {
        nsView.showTerminal(for: sessionID)
    }
}
