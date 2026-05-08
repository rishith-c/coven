import Foundation

struct InboxMessage: Identifiable, Codable, Sendable {
    let id: String
    let from: String
    let to: String
    let ts: String
    let subject: String
    let body: String
    let ref: String?

    init(id: String = "msg-\(UUID().uuidString)", from: String, to: String, subject: String, body: String, ref: String? = nil) {
        self.id = id
        self.from = from
        self.to = to
        self.ts = ISO8601DateFormatter().string(from: .now)
        self.subject = subject
        self.body = body
        self.ref = ref
    }

    var date: Date? {
        ISO8601DateFormatter().date(from: ts)
    }

    var isToUser: Bool { to == "user" }
}
