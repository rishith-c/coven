import SwiftUI
import SwiftData
import AppKit

struct ProjectWorkspaceView: View {
    @Bindable var project: Project

    @Environment(\.modelContext) private var context

    @State private var selectedSessionID: UUID? = nil
    @State private var showDocPanel = false
    @State private var activeDocKind: ClaudeDocAgent.DocKind = .prd
    @State private var panelHeight: CGFloat? = nil
    @State private var dragStartHeight: CGFloat? = nil
    @State private var showNewSessionPicker = false
    @State private var detectedCLIs: [AgentKind: DetectedCLI?] = [:]
    @State private var terminalHost = TerminalHostView()
    @State private var worktreeManager = WorktreeManager()
    @State private var diffTarget: AgentSession? = nil
    @State private var diffText: String = ""
    @State private var isCreatingSession = false
    @State private var availableBranches: [String] = []
    @State private var showContextPanel = false
    @State private var showInboxDrawer = false
    @State private var inboxMessages: [InboxMessage] = []
    @State private var inboxBus = InboxBus()
    @State private var showDiagnostics = false
    @State private var sessionError: String? = nil

    private var sessions: [AgentSession] { project.sessions }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                topBar

                Rectangle().fill(Color.ink3.opacity(0.18)).frame(height: 0.5)

                if !sessions.isEmpty {
                    AgentTabBar(
                        sessions: sessions,
                        selectedSessionID: $selectedSessionID,
                        onClose: closeSession,
                        onAdd: { showNewSessionPicker = true },
                        onRename: renameSession,
                        onDuplicate: duplicateSession,
                        onRevealWorktree: revealWorktree,
                        onShowDiff: showDiff,
                        onCloseAndDelete: closeAndDeleteSession
                    )
                }

                GeometryReader { geo in
                    VStack(spacing: 0) {
                        if let sessionID = selectedSessionID {
                            AgentTerminalContainer(sessionID: sessionID, host: terminalHost)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else if sessions.isEmpty {
                            EmptySessionsView(onStart: { showNewSessionPicker = true })
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else {
                            Text("Select a tab above")
                                .font(.covenBody)
                                .foregroundStyle(Color.ink2)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }

                        if showDocPanel {
                            PanelDragHandle()
                                .gesture(
                                    DragGesture()
                                        .onChanged { value in
                                            if dragStartHeight == nil {
                                                dragStartHeight = panelHeight ?? geo.size.height * 0.4
                                            }
                                            let proposed = (dragStartHeight ?? geo.size.height * 0.4) - value.translation.height
                                            panelHeight = max(200, min(geo.size.height * 0.75, proposed))
                                        }
                                        .onEnded { _ in dragStartHeight = nil }
                                )

                            DocChatPanel(
                                project: project,
                                activeDoc: $activeDocKind,
                                onClose: { withAnimation(.covenModal) { showDocPanel = false } }
                            )
                            .frame(height: panelHeight ?? geo.size.height * 0.4)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .animation(.covenModal, value: showDocPanel)
                }
            }

            if showInboxDrawer {
                InboxDrawer(
                    messages: inboxMessages,
                    sessionSlugs: sessions.map { $0.displayName.lowercased().replacingOccurrences(of: " ", with: "-") },
                    onClose: { withAnimation(.covenModal) { showInboxDrawer = false } },
                    onReply: sendInboxMessage
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if showContextPanel {
                ProjectContextPanel(
                    project: project,
                    onClose: { withAnimation(.covenModal) { showContextPanel = false } },
                    onOpenDocChat: { kind in
                        activeDocKind = kind
                        showDocPanel = true
                        withAnimation(.covenModal) { showContextPanel = false }
                    }
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(.covenModal, value: showContextPanel)
        .background(.clear)
        .popover(isPresented: $showNewSessionPicker, arrowEdge: .bottom) {
            NewSessionPicker(
                detectedCLIs: detectedCLIs,
                branches: availableBranches,
                onStart: startSession,
                onDismiss: { showNewSessionPicker = false }
            )
        }
        .sheet(item: $diffTarget) { session in
            DiffSheet(sessionName: session.displayName, diffText: diffText)
        }
        .overlay {
            if isCreatingSession {
                ZStack {
                    Color.black.opacity(0.25).ignoresSafeArea()
                    VStack(spacing: Spacing.s8) {
                        ProgressView().controlSize(.small).tint(Color.ink0)
                        Text("Creating session…")
                            .font(.covenLabel)
                            .foregroundStyle(Color.ink1)
                    }
                    .padding(Spacing.s16)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                            .fill(.thinMaterial)
                    )
                }
            }
        }
        .task { detectedCLIs = await CLIDetector.detectAll() }
        .onChange(of: showNewSessionPicker) { _, show in
            if show {
                let rootURL = project.rootURL
                Task { availableBranches = await worktreeManager.listBranches(projectRootURL: rootURL) }
            }
        }
        .onChange(of: selectedSessionID) { _, newID in
            if let newID, let session = sessions.first(where: { $0.id == newID }) {
                session.hasUnread = false
                try? context.save()
            }
        }
        .focusedValue(\.covenActions, CovenActionValues(
            newSession: { showNewSessionPicker = true },
            closeTab: {
                if let id = selectedSessionID, let session = sessions.first(where: { $0.id == id }) {
                    closeSession(session)
                }
            },
            toggleInbox: { withAnimation(.covenModal) { showInboxDrawer.toggle() } },
            toggleDocChat: { togglePanel(.prd) },
            toggleContext: { withAnimation(.covenModal) { showContextPanel.toggle() } },
            nextTab: { switchTab(offset: 1) },
            prevTab: { switchTab(offset: -1) },
            switchToTab: { index in
                let sorted = sessions.sorted { $0.sortIndex < $1.sortIndex }
                if index < sorted.count { selectedSessionID = sorted[index].id }
            },
            showDiagnostics: { showDiagnostics = true }
        ))
        .sheet(isPresented: $showDiagnostics) {
            DiagnosticsView()
                .frame(minWidth: 600, minHeight: 400)
        }
        .alert("Couldn't start the agent", isPresented: Binding(
            get: { sessionError != nil },
            set: { if !$0 { sessionError = nil } }
        )) {
            Button("OK") { sessionError = nil }
        } message: {
            Text(sessionError ?? "")
        }
    }

    private func switchTab(offset: Int) {
        let sorted = sessions.sorted { $0.sortIndex < $1.sortIndex }
        guard let currentID = selectedSessionID,
              let currentIdx = sorted.firstIndex(where: { $0.id == currentID }) else { return }
        let newIdx = (currentIdx + offset + sorted.count) % sorted.count
        selectedSessionID = sorted[newIdx].id
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: Spacing.s8) {
            Text(project.name)
                .font(.system(.headline, design: .rounded, weight: .semibold))
                .foregroundStyle(Color.ink0)
                .lineLimit(1)

            Spacer()

            DocTogglePill(kind: .prd, isActive: showDocPanel && activeDocKind == .prd) {
                togglePanel(.prd)
            }
            DocTogglePill(kind: .design, isActive: showDocPanel && activeDocKind == .design) {
                togglePanel(.design)
            }

            Button {
                withAnimation(.covenModal) { showContextPanel.toggle() }
            } label: {
                Image(systemName: "doc.plaintext")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(showContextPanel ? Color.covenAccent : Color.ink2)
                    .frame(width: 28, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                            .fill(showContextPanel ? Color.covenAccent.opacity(0.2) : Color.canvas3.opacity(0.45))
                    )
            }
            .buttonStyle(.plain)

            Button {
                refreshInbox()
                withAnimation(.covenModal) { showInboxDrawer.toggle() }
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "tray")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(showInboxDrawer ? Color.covenAccent : Color.ink2)
                        .frame(width: 28, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                                .fill(showInboxDrawer ? Color.covenAccent.opacity(0.2) : Color.canvas3.opacity(0.45))
                        )
                    if !inboxMessages.isEmpty {
                        Circle()
                            .fill(Color.covenAccent)
                            .frame(width: 6, height: 6)
                            .offset(x: -2, y: 2)
                    }
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, Spacing.s16)
        .frame(height: 44)
    }

    // MARK: - Actions

    private func togglePanel(_ kind: ClaudeDocAgent.DocKind) {
        withAnimation(.covenModal) {
            if showDocPanel && activeDocKind == kind {
                showDocPanel = false
            } else {
                activeDocKind = kind
                showDocPanel = true
            }
        }
    }

    private func startSession(kind: AgentKind, name: String, branchFrom: String, loadContext: Bool = true) {
        showNewSessionPicker = false
        guard let detected = detectedCLIs[kind], let cli = detected else { return }

        isCreatingSession = true
        let nextIndex = (sessions.map(\.sortIndex).max() ?? -1) + 1

        let projectID = project.id
        let projectRootURL = project.rootURL
        let projectRootPath = project.rootPath

        Task {
            defer { isCreatingSession = false }
            do {
                let sessionID = UUID()
                let worktreeURL = try await worktreeManager.createWorktree(
                    sessionID: sessionID, projectID: projectID,
                    projectRootURL: projectRootURL, from: branchFrom
                )
                let branch = await worktreeManager.branchName(sessionID: sessionID)

                let session = AgentSession(
                    id: sessionID,
                    project: project,
                    agentKind: kind,
                    displayName: name,
                    worktreePath: worktreeURL.path,
                    branchName: branch,
                    sortIndex: nextIndex
                )
                context.insert(session)
                try context.save()

                let writer = TranscriptWriter(sessionID: sessionID, worktreeURL: worktreeURL)
                let sid = sessionID
                _ = terminalHost.createTerminal(
                    sessionID: sid,
                    cli: cli,
                    worktreePath: worktreeURL.path,
                    projectRootPath: projectRootPath,
                    transcriptWriter: writer,
                    onStatusChange: { [weak session] status in
                        guard let session else { return }
                        session.status = status
                        session.lastActiveAt = .now
                        if status == .live && self.selectedSessionID != sid {
                            session.hasUnread = true
                        }
                        try? self.context.save()
                    }
                )

                if loadContext {
                    let prelude = SkillInstaller.preludeCommand(for: kind)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        if let tv = terminalHost.terminal(for: sid) {
                            tv.send(txt: prelude)
                        }
                    }
                }

                withAnimation(.covenTabSwitch) {
                    selectedSessionID = sid
                }
            } catch {
                sessionError = error.localizedDescription
            }
        }
    }

    private func closeSession(_ session: AgentSession) {
        terminalHost.terminateTerminal(for: session.id)
        if selectedSessionID == session.id {
            let remaining = sessions.filter { $0.id != session.id }.sorted { $0.sortIndex < $1.sortIndex }
            selectedSessionID = remaining.first?.id
        }
        context.delete(session)
        try? context.save()
    }

    private func closeAndDeleteSession(_ session: AgentSession) {
        let sid = session.id
        let pid = project.id
        let rootURL = project.rootURL
        terminalHost.terminateTerminal(for: sid)
        Task {
            try? await worktreeManager.removeWorktree(sessionID: sid, projectID: pid, projectRootURL: rootURL)
        }
        if selectedSessionID == sid {
            let remaining = sessions.filter { $0.id != sid }.sorted { $0.sortIndex < $1.sortIndex }
            selectedSessionID = remaining.first?.id
        }
        context.delete(session)
        try? context.save()
    }

    private func renameSession(_ session: AgentSession, _ newName: String) {
        session.displayName = newName
        try? context.save()
    }

    private func duplicateSession(_ session: AgentSession) {
        let kind = session.agentKind
        let name = "\(session.displayName) (copy)"
        let wtURL = session.worktreeURL
        Task {
            let ref = await worktreeManager.currentCommit(at: wtURL) ?? "HEAD"
            startSession(kind: kind, name: name, branchFrom: ref, loadContext: true)
        }
    }

    private func revealWorktree(_ session: AgentSession) {
        NSWorkspace.shared.activateFileViewerSelecting([session.worktreeURL])
    }

    private func showDiff(_ session: AgentSession) {
        let sid = session.id
        let pid = project.id
        let rootURL = project.rootURL
        Task {
            diffText = (try? await worktreeManager.diff(sessionID: sid, projectID: pid, projectRootURL: rootURL)) ?? ""
            diffTarget = session
        }
    }

    // MARK: - Inbox

    private func refreshInbox() {
        let rootPath = project.rootPath
        Task {
            inboxMessages = await inboxBus.allMessages(projectRootPath: rootPath)
        }
    }

    private func sendInboxMessage(to: String, body: String) {
        let rootPath = project.rootPath
        let activeSession = sessions.first { $0.id == selectedSessionID }
        let from = activeSession?.displayName.lowercased().replacingOccurrences(of: " ", with: "-") ?? "user"
        let msg = InboxMessage(from: from, to: to, subject: body, body: body)
        Task {
            try? await inboxBus.send(message: msg, projectRootPath: rootPath)
            refreshInbox()
        }
    }
}

// MARK: - Empty sessions

private struct EmptySessionsView: View {
    let onStart: () -> Void

    var body: some View {
        VStack(spacing: Spacing.s16) {
            Image(systemName: "terminal")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(Color.ink2)

            VStack(spacing: Spacing.s4) {
                Text("No agent sessions yet")
                    .font(.covenBody)
                    .foregroundStyle(Color.ink1)
                Text("Start one to spawn an AI coding agent in its own worktree.")
                    .font(.covenLabel)
                    .foregroundStyle(Color.ink2)
            }

            Button(action: onStart) {
                Text("Start your first agent session")
                    .font(.system(.body, design: .default, weight: .medium))
                    .foregroundStyle(Color.ink0)
                    .padding(.horizontal, Spacing.s16)
                    .padding(.vertical, Spacing.s8)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                            .fill(Color.covenAccent.opacity(0.25))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                            .strokeBorder(Color.covenAccent.opacity(0.5), lineWidth: 0.5)
                    )
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Doc toggle pill

struct DocTogglePill: View {
    let kind: ClaudeDocAgent.DocKind
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: kind == .prd ? "doc.text.fill" : "paintbrush.fill")
                    .font(.system(size: 10, weight: .medium))
                Text(kind.displayName)
                    .font(.system(size: 11, weight: .medium))
            }
            .padding(.horizontal, Spacing.s8)
            .padding(.vertical, 4)
            .foregroundStyle(isActive ? Color.ink0 : Color.ink2)
            .background(
                Capsule().fill(isActive ? Color.covenAccent.opacity(0.25) : Color.canvas3.opacity(0.45))
            )
            .overlay(
                Capsule().strokeBorder(isActive ? Color.covenAccent.opacity(0.5) : Color.ink3.opacity(0.25), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
        .animation(.covenHover, value: isActive)
    }
}

// MARK: - Drag handle

struct PanelDragHandle: View {
    var body: some View {
        Rectangle()
            .fill(Color.ink3.opacity(0.18))
            .frame(height: 1)
            .overlay(alignment: .center) {
                Capsule()
                    .fill(Color.ink2.opacity(0.5))
                    .frame(width: 36, height: 4)
            }
            .frame(height: 12)
            .contentShape(Rectangle())
    }
}
