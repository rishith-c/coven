import SwiftUI

struct InboxDrawer: View {
    let messages: [InboxMessage]
    let sessionSlugs: [String]
    let onClose: () -> Void
    let onReply: (String, String) -> Void

    @State private var filter: InboxFilter = .all
    @State private var expandedMessageID: String? = nil
    @State private var showCompose = false
    @State private var composeTo = ""
    @State private var composeSubject = ""
    @State private var composeBody = ""

    enum InboxFilter: String, CaseIterable { case all, unread, atMe }

    private var filteredMessages: [InboxMessage] {
        switch filter {
        case .all: return messages
        case .unread: return messages
        case .atMe: return messages.filter { $0.isToUser }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Inbox")
                    .font(.system(.headline, design: .default, weight: .semibold))
                    .foregroundStyle(Color.ink0)
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.ink2)
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(Color.canvas3.opacity(0.6)))
                }
                .buttonStyle(.plain)
            }
            .padding(Spacing.s12)

            HStack(spacing: Spacing.s4) {
                ForEach(InboxFilter.allCases, id: \.rawValue) { f in
                    FilterPill(label: f.rawValue.capitalized, isActive: filter == f) { filter = f }
                }
            }
            .padding(.horizontal, Spacing.s12)
            .padding(.bottom, Spacing.s8)

            Rectangle().fill(Color.ink3.opacity(0.18)).frame(height: 0.5)

            if filteredMessages.isEmpty {
                VStack(spacing: Spacing.s8) {
                    Image(systemName: "tray")
                        .font(.system(size: 24, weight: .light))
                        .foregroundStyle(Color.ink2)
                    Text("No messages")
                        .font(.covenBody)
                        .foregroundStyle(Color.ink1)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: Spacing.s4) {
                        ForEach(filteredMessages) { msg in
                            InboxRow(
                                message: msg,
                                isExpanded: expandedMessageID == msg.id,
                                onToggle: { expandedMessageID = expandedMessageID == msg.id ? nil : msg.id },
                                onReply: { showComposeFor(msg) }
                            )
                        }
                    }
                    .padding(Spacing.s8)
                }
            }

            if showCompose {
                composeBar
            }
        }
        .frame(width: 300)
        .background(Color.canvas2.opacity(0.92))
        .overlay(alignment: .leading) {
            Rectangle().fill(Color.ink3.opacity(0.22)).frame(width: 0.5)
        }
    }

    // MARK: - Compose

    private var composeBar: some View {
        VStack(spacing: Spacing.s8) {
            Rectangle().fill(Color.ink3.opacity(0.18)).frame(height: 0.5)

            VStack(alignment: .leading, spacing: Spacing.s4) {
                HStack {
                    Text("To:")
                        .font(.covenLabel)
                        .foregroundStyle(Color.ink2)
                    Picker("", selection: $composeTo) {
                        ForEach(sessionSlugs, id: \.self) { slug in
                            Text(slug).tag(slug)
                        }
                        Text("user").tag("user")
                    }
                    .labelsHidden()
                    .frame(maxWidth: 140)
                }

                TextField("Subject", text: $composeSubject)
                    .textFieldStyle(.plain)
                    .font(.covenLabel)
                    .foregroundStyle(Color.ink0)

                TextField("Body", text: $composeBody, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.covenBody)
                    .foregroundStyle(Color.ink0)
                    .lineLimit(2...5)

                HStack {
                    Spacer()
                    Button("Send") { sendComposed() }
                        .buttonStyle(.plain)
                        .font(.covenLabel)
                        .foregroundStyle(Color.covenAccent)
                    Button("Cancel") { showCompose = false }
                        .buttonStyle(.plain)
                        .font(.covenLabel)
                        .foregroundStyle(Color.ink2)
                }
            }
            .padding(Spacing.s8)
        }
    }

    private func showComposeFor(_ msg: InboxMessage) {
        composeTo = msg.from
        composeSubject = "Re: \(msg.subject)"
        composeBody = ""
        showCompose = true
    }

    private func sendComposed() {
        guard !composeTo.isEmpty, !composeSubject.isEmpty else { return }
        onReply(composeTo, composeBody.isEmpty ? composeSubject : composeBody)
        showCompose = false
        composeSubject = ""
        composeBody = ""
    }
}

// MARK: - Inbox row

private struct InboxRow: View {
    let message: InboxMessage
    let isExpanded: Bool
    let onToggle: () -> Void
    let onReply: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Button(action: onToggle) {
                HStack(spacing: Spacing.s8) {
                    AgentBadge(name: message.from)
                    if !message.isToUser {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 8))
                            .foregroundStyle(Color.ink2)
                        AgentBadge(name: message.to)
                    }
                    Spacer()
                    Text(shortTime)
                        .font(.system(.caption2, design: .default))
                        .foregroundStyle(Color.ink2)
                }
            }
            .buttonStyle(.plain)

            Text(message.subject)
                .font(.covenLabel)
                .foregroundStyle(Color.ink0)
                .lineLimit(isExpanded ? nil : 1)

            if isExpanded {
                Text(message.body)
                    .font(.covenBody)
                    .foregroundStyle(Color.ink1)
                    .textSelection(.enabled)

                if let ref = message.ref {
                    Text(ref)
                        .font(.covenMono)
                        .foregroundStyle(Color.ink2)
                        .lineLimit(1)
                }

                Button("Reply") { onReply() }
                    .buttonStyle(.plain)
                    .font(.covenLabel)
                    .foregroundStyle(Color.covenAccent)
            }
        }
        .padding(Spacing.s8)
        .background(
            RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                .fill(isExpanded ? Color.canvas3.opacity(0.4) : Color.clear)
        )
    }

    private var shortTime: String {
        guard let date = message.date else { return message.ts }
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

private struct AgentBadge: View {
    let name: String
    var body: some View {
        Text(name)
            .font(.system(.caption2, design: .monospaced, weight: .medium))
            .foregroundStyle(Color.ink0)
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
            .background(
                Capsule().fill(Color.canvas3.opacity(0.6))
            )
    }
}

private struct FilterPill: View {
    let label: String
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(.caption2, design: .default, weight: .medium))
                .foregroundStyle(isActive ? Color.ink0 : Color.ink2)
                .padding(.horizontal, Spacing.s8)
                .padding(.vertical, 3)
                .background(
                    Capsule().fill(isActive ? Color.covenAccent.opacity(0.25) : Color.canvas3.opacity(0.4))
                )
        }
        .buttonStyle(.plain)
    }
}
