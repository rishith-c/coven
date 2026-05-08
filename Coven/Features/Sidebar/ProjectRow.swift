import SwiftUI
import SwiftData

struct ProjectRow: View {
    @Bindable var project: Project
    @Binding var selectedID: PersistentIdentifier?

    @Environment(\.modelContext) private var context
    @Environment(ProjectStore.self) private var store

    @State private var hovering = false
    @State private var renaming = false
    @State private var draftName: String = ""

    private var isSelected: Bool {
        selectedID == project.persistentModelID
    }

    var body: some View {
        Button {
            selectedID = project.persistentModelID
            store.touchOpened(project, context: context)
        } label: {
            HStack(spacing: Spacing.s8) {
                StatusDot(status: aggregatedStatus, hasUnread: hasAnyUnread)

                if renaming {
                    TextField("", text: $draftName)
                        .textFieldStyle(.plain)
                        .font(.covenBody)
                        .foregroundStyle(Color.ink0)
                        .onSubmit { commitRename() }
                        .onExitCommand { renaming = false }
                } else {
                    Text(project.name)
                        .font(.covenBody)
                        .foregroundStyle(Color.ink0)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }

                Spacer()

                if project.pinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Color.ink2)
                } else if hovering {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.ink2)
                }
            }
            .padding(.horizontal, Spacing.s8)
            .padding(.vertical, Spacing.s8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(rowBackground)
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.covenHover, value: hovering)
        .animation(.covenTabSwitch, value: isSelected)
        .contextMenu {
            Button("Rename") {
                draftName = project.name
                renaming = true
            }
            Button(project.pinned ? "Unpin" : "Pin") {
                store.togglePin(project, context: context)
            }
            Divider()
            Button("Show in Finder") {
                store.revealInFinder(project)
            }
            Divider()
            Button("Remove from Coven", role: .destructive) {
                if isSelected { selectedID = nil }
                store.remove(project, context: context)
            }
        }
    }

    @ViewBuilder
    private var rowBackground: some View {
        if isSelected {
            RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                .fill(.thinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                        .strokeBorder(Color.covenAccent.opacity(0.45), lineWidth: 0.8)
                )
        } else if hovering {
            RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                .fill(Color.canvas3.opacity(0.55))
        } else {
            Color.clear
        }
    }

    private var aggregatedStatus: SessionStatus {
        if project.sessions.contains(where: { $0.status == .error }) { return .error }
        if project.sessions.contains(where: { $0.status == .live }) { return .live }
        return .idle
    }

    private var hasAnyUnread: Bool {
        project.sessions.contains(where: { $0.hasUnread })
    }

    private func commitRename() {
        store.rename(project, to: draftName, context: context)
        renaming = false
    }
}

struct StatusDot: View {
    let status: SessionStatus
    var hasUnread: Bool = false

    @State private var pulsing = false

    var body: some View {
        ZStack {
            if hasUnread {
                Circle()
                    .fill(Color.statusUnread)
                    .frame(width: 6, height: 6)
            } else {
                Circle()
                    .fill(status.dotColor)
                    .frame(width: 6, height: 6)
                    .opacity(status == .live ? (pulsing ? 1.0 : 0.55) : 0.85)
            }
        }
        .frame(width: 8, height: 8)
        .onAppear {
            if status == .live {
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                    pulsing = true
                }
            }
        }
    }
}
