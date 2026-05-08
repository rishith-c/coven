import SwiftUI

// MARK: - Chat message model

struct ChatMessage: Identifiable {
    let id: UUID
    enum Role { case user, assistant, tool, error }
    let role: Role
    var text: String

    init(id: UUID = UUID(), role: Role, text: String) {
        self.id = id
        self.role = role
        self.text = text
    }
}

// MARK: - Panel

struct DocChatPanel: View {
    let project: Project
    @Binding var activeDoc: ClaudeDocAgent.DocKind
    let onClose: () -> Void

    @State private var agent = ClaudeDocAgent()
    @State private var messagesByDoc: [ClaudeDocAgent.DocKind: [ChatMessage]] = [.prd: [], .design: []]
    @State private var inputText = ""
    @State private var isStreaming = false
    @State private var streamingMessageID: UUID? = nil
    @State private var claudeAvailable: Bool? = nil
    @State private var streamTask: Task<Void, Never>? = nil

    private var currentMessages: [ChatMessage] { messagesByDoc[activeDoc] ?? [] }

    var body: some View {
        VStack(spacing: 0) {
            DocChatHeader(activeDoc: $activeDoc, onClose: onClose)

            Rectangle().fill(Color.ink3.opacity(0.18)).frame(height: 0.5)

            if claudeAvailable == false {
                ClaudeNotFoundBanner()
            }

            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    if currentMessages.isEmpty {
                        EmptyDocState(docKind: activeDoc) { prefillTemplate() }
                            .padding(.top, Spacing.s48)
                    } else {
                        LazyVStack(alignment: .leading, spacing: Spacing.s12) {
                            ForEach(currentMessages) { msg in
                                chatBubble(for: msg).id(msg.id)
                            }
                        }
                        .padding(Spacing.s16)
                    }
                }
                .onChange(of: currentMessages.count) { _, _ in
                    if let last = currentMessages.last {
                        withAnimation(.easeOut(duration: 0.1)) { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }

            DocChatInputBar(
                text: $inputText,
                isStreaming: isStreaming,
                isDisabled: claudeAvailable == false,
                docKind: activeDoc,
                onSend: sendMessage,
                onStop: stopStreaming
            )
        }
        .background(
            UnevenRoundedRectangle(topLeadingRadius: Radius.panel, topTrailingRadius: Radius.panel)
                .fill(Color.canvas2.opacity(0.92))
        )
        .task { claudeAvailable = ClaudeDocAgent.claudePath() != nil }
    }

    // MARK: - Actions

    private func sendMessage() {
        let prompt = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty else { return }
        inputText = ""
        messagesByDoc[activeDoc, default: []].append(ChatMessage(role: .user, text: prompt))
        isStreaming = true
        streamingMessageID = nil

        let stream = agent.send(prompt: prompt, docKind: activeDoc, projectRootPath: project.rootPath)
        streamTask = Task {
            for await event in stream { handleEvent(event) }
            isStreaming = false
            streamingMessageID = nil
        }
    }

    private func handleEvent(_ event: ClaudeDocAgent.StreamEvent) {
        switch event.kind {
        case .assistantText:
            if let id = streamingMessageID,
               let idx = messagesByDoc[activeDoc]?.firstIndex(where: { $0.id == id }) {
                messagesByDoc[activeDoc]?[idx].text = event.payload
            } else {
                let msg = ChatMessage(role: .assistant, text: event.payload)
                messagesByDoc[activeDoc, default: []].append(msg)
                streamingMessageID = msg.id
            }
        case .toolUse:
            streamingMessageID = nil
            messagesByDoc[activeDoc, default: []].append(ChatMessage(role: .tool, text: event.payload))
        case .done:
            streamingMessageID = nil
        case .error:
            streamingMessageID = nil
            if !event.payload.isEmpty {
                messagesByDoc[activeDoc, default: []].append(ChatMessage(role: .error, text: event.payload))
            }
        }
    }

    private func stopStreaming() {
        agent.cancel()
        streamTask?.cancel()
        isStreaming = false
        streamingMessageID = nil
    }

    private func prefillTemplate() {
        inputText = activeDoc == .prd
            ? "Here's what I'm building: "
            : "Here's the look and feel I want: "
    }

    @ViewBuilder
    private func chatBubble(for message: ChatMessage) -> some View {
        switch message.role {
        case .user: UserBubble(text: message.text)
        case .assistant: AssistantTextView(text: message.text)
        case .tool: ToolChipView(text: message.text)
        case .error: ErrorTextView(text: message.text)
        }
    }
}

// MARK: - Header

private struct DocChatHeader: View {
    @Binding var activeDoc: ClaudeDocAgent.DocKind
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: Spacing.s8) {
            Picker("", selection: $activeDoc) {
                ForEach(ClaudeDocAgent.DocKind.allCases) { kind in
                    Text(kind.displayName).tag(kind)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 160)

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
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
    }
}

// MARK: - Message bubbles

private struct UserBubble: View {
    let text: String
    var body: some View {
        HStack { Spacer(minLength: 0) }
            .overlay(alignment: .trailing) {
                Text(text)
                    .font(.covenBody)
                    .foregroundStyle(Color.ink0)
                    .padding(.horizontal, Spacing.s12)
                    .padding(.vertical, Spacing.s8)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                            .fill(Color.canvas2)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                            .strokeBorder(Color.ink3.opacity(0.25), lineWidth: 0.5)
                    )
                    .frame(maxWidth: 400, alignment: .trailing)
            }
    }
}

private struct AssistantTextView: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.covenBody)
            .foregroundStyle(Color.ink0)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .transition(.asymmetric(
                insertion: .opacity.combined(with: .offset(y: 8)),
                removal: .opacity
            ))
    }
}

private struct ToolChipView: View {
    let text: String

    private var label: String {
        switch text {
        case "Read": "Read file"
        case "Edit": "Edited file"
        case "Write": "Wrote file"
        default: "Used \(text)"
        }
    }

    private var icon: String {
        text == "Read" ? "doc.text.magnifyingglass" : "pencil.line"
    }

    var body: some View {
        HStack(spacing: Spacing.s4) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .medium))
            Text(label)
                .font(.system(.caption2, design: .default, weight: .medium))
                .italic()
        }
        .foregroundStyle(Color.ink2)
        .padding(.horizontal, Spacing.s8)
        .padding(.vertical, 3)
        .background(
            Capsule().fill(Color.canvas3.opacity(0.5))
        )
    }
}

private struct ErrorTextView: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.covenLabel)
            .foregroundStyle(Color.statusError)
            .lineLimit(4)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Empty state

private struct EmptyDocState: View {
    let docKind: ClaudeDocAgent.DocKind
    let onTemplate: () -> Void

    var body: some View {
        VStack(spacing: Spacing.s12) {
            Image(systemName: docKind == .prd ? "doc.text.fill" : "paintbrush.fill")
                .font(.system(size: 24, weight: .light))
                .foregroundStyle(Color.ink2)

            Text(docKind == .prd
                ? "Talk to me about what you're building.\nI'll write it into PRD.md."
                : "Tell me how this should look and feel.\nI'll codify it in DESIGN.md.")
                .font(.covenBody)
                .foregroundStyle(Color.ink1)
                .multilineTextAlignment(.center)

            Button(action: onTemplate) {
                Text("Start with a template")
                    .font(.covenLabel)
                    .foregroundStyle(Color.covenAccent)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Claude not found

private struct ClaudeNotFoundBanner: View {
    var body: some View {
        HStack(spacing: Spacing.s8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Color.statusError)
            VStack(alignment: .leading, spacing: 2) {
                Text("Claude Code not detected")
                    .font(.covenLabel)
                    .foregroundStyle(Color.ink0)
                Text("npm install -g @anthropic-ai/claude-code")
                    .font(.covenMono)
                    .foregroundStyle(Color.ink2)
                    .textSelection(.enabled)
            }
            Spacer()
        }
        .padding(Spacing.s12)
        .background(Color.statusError.opacity(0.08))
    }
}

// MARK: - Input bar

private struct DocChatInputBar: View {
    @Binding var text: String
    let isStreaming: Bool
    let isDisabled: Bool
    let docKind: ClaudeDocAgent.DocKind
    let onSend: () -> Void
    let onStop: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(Color.ink3.opacity(0.18)).frame(height: 0.5)

            HStack(alignment: .bottom, spacing: Spacing.s8) {
                TextField("Describe a change…", text: $text, axis: .vertical)
                    .font(.covenMono)
                    .foregroundStyle(Color.ink0)
                    .textFieldStyle(.plain)
                    .lineLimit(1...5)
                    .disabled(isDisabled || isStreaming)
                    .onSubmit { if !isStreaming { onSend() } }

                if isStreaming {
                    Button(action: onStop) {
                        Image(systemName: "stop.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(Color.statusError)
                    }
                    .buttonStyle(.plain)
                } else {
                    Button(action: onSend) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(text.trimmingCharacters(in: .whitespaces).isEmpty || isDisabled
                                ? Color.ink2 : Color.covenAccent)
                    }
                    .buttonStyle(.plain)
                    .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty || isDisabled)
                }
            }
            .padding(.horizontal, Spacing.s12)
            .padding(.vertical, Spacing.s8)
            .background(
                RoundedRectangle(cornerRadius: Radius.input, style: .continuous)
                    .fill(Color.canvas1.opacity(0.28))
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
            )
            .padding(.horizontal, Spacing.s12)
            .padding(.top, Spacing.s8)

            Text("Each message reads \(docKind.fileName) fresh · via Claude Code")
                .font(.system(.caption2, design: .default, weight: .regular))
                .foregroundStyle(Color.ink2)
                .padding(.top, Spacing.s4)
                .padding(.bottom, Spacing.s8)
        }
    }
}
