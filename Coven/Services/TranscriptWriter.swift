import Foundation

final class TranscriptWriter: @unchecked Sendable {
    enum Direction: String { case stdin, stdout }

    private let fileHandle: FileHandle?
    private var buffer = Data()
    private let bufferThreshold = 1024

    init(sessionID: UUID, worktreeURL: URL) {
        let dir = worktreeURL
            .appendingPathComponent(".coven", isDirectory: true)
            .appendingPathComponent("sessions", isDirectory: true)
            .appendingPathComponent(sessionID.uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let file = dir.appendingPathComponent("transcript.jsonl")
        if !FileManager.default.fileExists(atPath: file.path) {
            FileManager.default.createFile(atPath: file.path, contents: nil)
        }
        fileHandle = try? FileHandle(forWritingTo: file)
        fileHandle?.seekToEndOfFile()
    }

    func write(_ data: ArraySlice<UInt8>, direction: Direction) {
        buffer.append(contentsOf: data)
        guard buffer.count >= bufferThreshold else { return }
        flush(direction: direction)
    }

    func flush(direction: Direction) {
        guard !buffer.isEmpty else { return }
        let encoded = buffer.base64EncodedString()
        let line: [String: Any] = [
            "ts": ISO8601DateFormatter().string(from: .now),
            "dir": direction.rawValue,
            "data": encoded,
            "bytes": buffer.count,
        ]
        if let json = try? JSONSerialization.data(withJSONObject: line),
           var str = String(data: json, encoding: .utf8) {
            str += "\n"
            fileHandle?.write(str.data(using: .utf8) ?? Data())
        }
        buffer.removeAll(keepingCapacity: true)
    }

    deinit {
        flush(direction: .stdout)
        try? fileHandle?.close()
    }
}
