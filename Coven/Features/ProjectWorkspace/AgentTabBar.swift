import SwiftUI
import SwiftData

struct AgentTabBar: View {
    let sessions: [AgentSession]
    @Binding var selectedSessionID: UUID?
    let onClose: (AgentSession) -> Void
    let onAdd: () -> Void
    let onRename: (AgentSession, String) -> Void
    let onDuplicate: (AgentSession) -> Void
    let onRevealWorktree: (AgentSession) -> Void
    let onShowDiff: (AgentSession) -> Void
    let onCloseAndDelete: (AgentSession) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.s4) {
                    ForEach(sortedSessions) { session in
                        AgentTab(
                            session: session,
                            isActive: selectedSessionID == session.id,
                            onSelect: { selectedSessionID = session.id },
                            onClose: { onClose(session) },
                            onRename: { onRename(session, $0) },
                            onDuplicate: { onDuplicate(session) },
                            onRevealWorktree: { onRevealWorktree(session) },
                            onShowDiff: { onShowDiff(session) },
                            onCloseAndDelete: { onCloseAndDelete(session) }
                        )
                    }
                }
                .padding(.horizontal, Spacing.s8)
            }

            Spacer(minLength: 0)

            Button(action: onAdd) {
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.ink1)
                    .frame(width: 28, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                            .fill(Color.canvas3.opacity(0.45))
                    )
            }
            .buttonStyle(.plain)
            .padding(.trailing, Spacing.s8)
        }
        .frame(height: 36)
        .covenGlass(radius: 0)
    }

    private var sortedSessions: [AgentSession] {
        sessions.sorted { $0.sortIndex < $1.sortIndex }
    }
}

// MARK: - Single tab

private struct AgentTab: View {
    let session: AgentSession
    let isActive: Bool
    let onSelect: () -> Void
    let onClose: () -> Void
    let onRename: (String) -> Void
    let onDuplicate: () -> Void
    let onRevealWorktree: () -> Void
    let onShowDiff: () -> Void
    let onCloseAndDelete: () -> Void

    @State private var hovering = false
    @State private var renaming = false
    @State private var draftName = ""

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: Spacing.s4) {
                Image(systemName: session.agentKind.icon)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.ink0)

                if renaming {
                    TextField("", text: $draftName)
                        .textFieldStyle(.plain)
                        .font(.system(.caption, design: .default, weight: .medium))
                        .foregroundStyle(Color.ink0)
                        .frame(maxWidth: 100)
                        .onSubmit { commitRename() }
                        .onExitCommand { renaming = false }
                } else {
                    Text(displayName)
                        .font(.system(.caption, design: .default, weight: .medium))
                        .foregroundStyle(Color.ink0)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }

                Spacer(minLength: 0)

                if hovering {
                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(Color.ink2)
                            .frame(width: 14, height: 14)
                            .background(Circle().fill(Color.canvas3.opacity(0.6)))
                    }
                    .buttonStyle(.plain)
                } else {
                    StatusDot(status: session.status, hasUnread: session.hasUnread)
                }
            }
            .padding(.horizontal, Spacing.s8)
            .frame(width: 140, height: 28)
            .background(tabBackground)
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.covenHover, value: hovering)
        .animation(.covenTabSwitch, value: isActive)
        .transition(.asymmetric(
            insertion: .scale(scale: 0.9).combined(with: .opacity),
            removal: .opacity.combined(with: .move(edge: .leading))
        ))
        .contextMenu {
            Button("Rename") {
                draftName = session.displayName
                renaming = true
            }
            Button("Duplicate") { onDuplicate() }
            Divider()
            Button("Show Worktree in Finder") { onRevealWorktree() }
            Button("Show Diff vs Main") { onShowDiff() }
            Divider()
            Button("Close Tab") { onClose() }
            Button("Close + Delete Worktree", role: .destructive) { onCloseAndDelete() }
        }
    }

    private var displayName: String {
        let prefix = session.hasUnread ? "• " : ""
        return prefix + session.displayName
    }

    @ViewBuilder
    private var tabBackground: some View {
        if isActive {
            RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                .fill(Color.canvas2)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(Color.covenAccent)
                        .frame(height: 1)
                        .padding(.horizontal, 2)
                }
        } else if hovering {
            RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                .fill(Color.canvas3.opacity(0.5))
        } else {
            Color.clear
        }
    }

    private func commitRename() {
        let trimmed = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { onRename(trimmed) }
        renaming = false
    }
}
