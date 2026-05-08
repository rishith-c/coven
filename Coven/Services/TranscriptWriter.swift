import Foundation

final class TranscriptWriter: @unchecked Sendable {
    enum Direction: String { case stdin, stdout }

    private let fileHandle: FileHandle?
    private var buffer = Data()
    private let bufferThreshold = 1024
    private let lock = NSLock()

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
        lock.lock()
        buffer.append(contentsOf: data)
        let shouldFlush = buffer.count >= bufferThreshold
        lock.unlock()
        if shouldFlush { flush(direction: direction) }
    }

    func flush(direction: Direction) {
        lock.lock()
        guard !buffer.isEmpty else { lock.unlock(); return }
        let encoded = buffer.base64EncodedString()
        let count = buffer.count
        buffer.removeAll(keepingCapacity: true)
        lock.unlock()

        let line: [String: Any] = [
            "ts": ISO8601DateFormatter().string(from: .now),
            "dir": direction.rawValue,
            "data": encoded,
            "bytes": count,
        ]
        if let json = try? JSONSerialization.data(withJSONObject: line),
           var str = String(data: json, encoding: .utf8) {
            str += "\n"
            fileHandle?.write(str.data(using: .utf8) ?? Data())
        }
    }

    deinit {
        flush(direction: .stdout)
        try? fileHandle?.close()
    }
}
