import SwiftUI
import AppKit

struct DiagnosticsView: View {
    @State private var logContent = ""
    @State private var isGeneratingBundle = false
    @State private var bundlePath: String?

    private var logFileURL: URL {
        URL.applicationSupportDirectory
            .appendingPathComponent("Coven/coven.log")
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Diagnostics")
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundStyle(Color.ink0)
                Spacer()
                Button("Reveal Log in Finder") { revealLog() }
                Button("Generate Bundle") { generateBundle() }
                    .disabled(isGeneratingBundle)
            }
            .padding(Spacing.s16)

            Divider()

            ScrollView {
                Text(logContent.isEmpty ? "No log entries yet." : logContent)
                    .font(.covenMono)
                    .foregroundStyle(logContent.isEmpty ? Color.ink2 : Color.ink1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.s16)
                    .textSelection(.enabled)
            }

            if let path = bundlePath {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.statusLive)
                    Text("Bundle saved to \(path)")
                        .font(.covenLabel)
                        .foregroundStyle(Color.ink1)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer()
                }
                .padding(Spacing.s12)
                .background(Color.canvas1)
            }
        }
        .frame(minWidth: 600, minHeight: 400)
        .background(Color.canvas0)
        .task { loadLog() }
    }

    private func loadLog() {
        guard let handle = try? FileHandle(forReadingFrom: logFileURL) else {
            logContent = ""
            return
        }
        defer { try? handle.close() }
        let maxBytes = 512 * 1024
        let fileSize = handle.seekToEndOfFile()
        if fileSize > maxBytes {
            handle.seek(toFileOffset: fileSize - UInt64(maxBytes))
            if let data = try? handle.readToEnd(), let str = String(data: data, encoding: .utf8) {
                logContent = "…(truncated to last 512 KB)\n\n" + str
            }
        } else {
            handle.seek(toFileOffset: 0)
            if let data = try? handle.readToEnd(), let str = String(data: data, encoding: .utf8) {
                logContent = str
            }
        }
    }

    private func revealLog() {
        let fm = FileManager.default
        if !fm.fileExists(atPath: logFileURL.path) {
            fm.createFile(atPath: logFileURL.path, contents: nil)
        }
        NSWorkspace.shared.selectFile(logFileURL.path, inFileViewerRootedAtPath: "")
    }

    private func generateBundle() {
        isGeneratingBundle = true
        Task {
            let path = await DiagnosticBundleGenerator.generate()
            await MainActor.run {
                bundlePath = path
                isGeneratingBundle = false
            }
        }
    }
}

// MARK: - Bundle generator

enum DiagnosticBundleGenerator {
    static func generate() async -> String? {
        let fm = FileManager.default
        let tempDir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("CovenDiagnostics-\(UUID().uuidString.prefix(8))", isDirectory: true)
        try? fm.createDirectory(at: tempDir, withIntermediateDirectories: true)

        let logURL = URL.applicationSupportDirectory.appendingPathComponent("Coven/coven.log")
        if fm.fileExists(atPath: logURL.path) {
            try? fm.copyItem(at: logURL, to: tempDir.appendingPathComponent("coven.log"))
        }

        var info: [String: String] = [:]
        info["app_version"] = "0.1.0"
        info["build"] = "1"
        info["os_version"] = ProcessInfo.processInfo.operatingSystemVersionString
        info["mac_model"] = Host.current().localizedName ?? "unknown"

        let clis = await CLIDetector.detectAll()
        for (kind, detected) in clis {
            if let cli = detected {
                info["cli_\(kind.rawValue)"] = "\(cli.version ?? "unknown") at [path redacted]"
            } else {
                info["cli_\(kind.rawValue)"] = "not installed"
            }
        }

        let infoData = try? JSONSerialization.data(
            withJSONObject: info,
            options: [.prettyPrinted, .sortedKeys]
        )
        if let data = infoData {
            try? data.write(to: tempDir.appendingPathComponent("system-info.json"))
        }

        let desktopURL = fm.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
        let zipName = "Coven-Diagnostics.zip"
        let zipURL = desktopURL.appendingPathComponent(zipName)

        try? fm.removeItem(at: zipURL)

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/zip")
        process.arguments = ["-r", "-j", zipURL.path, tempDir.path]
        try? process.run()
        process.waitUntilExit()

        try? fm.removeItem(at: tempDir)

        return process.terminationStatus == 0 ? zipURL.path : nil
    }
}
