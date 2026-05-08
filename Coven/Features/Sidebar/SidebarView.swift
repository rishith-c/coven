import SwiftUI
import SwiftData

enum SidebarMode: String, CaseIterable, Identifiable {
    case chat, list, code
    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .chat: return "bubble.left"
        case .list: return "list.bullet"
        case .code: return "chevron.left.forwardslash.chevron.right"
        }
    }

    var enabled: Bool { self == .list }

    var disabledTooltip: String { "v2" }
}

struct SidebarView: View {
    @Binding var selectedProjectID: PersistentIdentifier?

    @Environment(\.modelContext) private var context
    @Environment(ProjectStore.self) private var store

    @Query(sort: [SortDescriptor(\Project.lastOpenedAt, order: .reverse)])
    private var allProjects: [Project]

    @State private var mode: SidebarMode = .list

    private var pinned: [Project] { allProjects.filter(\.pinned) }
    private var recents: [Project] {
        allProjects
            .filter { !$0.pinned }
            .prefix(12)
            .map { $0 }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.top, Spacing.s32)
                .padding(.horizontal, Spacing.s16)
                .padding(.bottom, Spacing.s12)

            ModeSegmentedControl(mode: $mode)
                .padding(.horizontal, Spacing.s16)
                .padding(.bottom, Spacing.s16)

            primaryActions
                .padding(.horizontal, Spacing.s8)
                .padding(.bottom, Spacing.s20)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: Spacing.s24) {
                    PinnedSection(
                        projects: pinned,
                        selectedID: $selectedProjectID
                    )
                    RecentsSection(
                        projects: recents,
                        selectedID: $selectedProjectID
                    )
                }
                .padding(.horizontal, Spacing.s8)
                .padding(.bottom, Spacing.s16)
            }

            Spacer(minLength: 0)

            footer
                .padding(.horizontal, Spacing.s16)
                .padding(.bottom, Spacing.s16)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .covenSidebar()
    }

    // MARK: - Header / Footer

    private var header: some View {
        HStack(spacing: Spacing.s8) {
            CovenAppMark()
                .frame(width: 22, height: 22)
            Text("Coven")
                .font(.covenDisplay)
                .foregroundStyle(Color.ink0)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            Spacer(minLength: Spacing.s8)
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.ink2)
        }
    }

    private var footer: some View {
        HStack(spacing: Spacing.s8) {
            Image(systemName: "gearshape")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.ink2)
            Text("Settings")
                .font(.covenLabel)
                .foregroundStyle(Color.ink2)
            Spacer()
        }
        .opacity(0.85)
    }

    // MARK: - Primary actions

    private var primaryActions: some View {
        VStack(spacing: 2) {
            SidebarActionRow(
                symbol: "plus",
                label: "New project",
                shortcut: "⌘N"
            ) {
                Task { await store.pickAndAddProject(context: context) }
            }
            SidebarActionRow(
                symbol: "calendar.badge.clock",
                label: "Routines",
                shortcut: nil,
                disabledTooltip: "v2"
            )
            SidebarActionRow(
                symbol: "slider.horizontal.3",
                label: "Customize",
                shortcut: nil,
                disabledTooltip: "v2"
            )
        }
    }
}

// MARK: - Mode segmented control

private struct ModeSegmentedControl: View {
    @Binding var mode: SidebarMode

    var body: some View {
        HStack(spacing: 4) {
            ForEach(SidebarMode.allCases) { m in
                ModeButton(mode: m, selected: mode == m) {
                    if m.enabled { mode = m }
                }
            }
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: Radius.button + 2, style: .continuous)
                .fill(Color.canvas3.opacity(0.45))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.button + 2, style: .continuous)
                .strokeBorder(Color.ink3.opacity(0.25), lineWidth: 0.5)
        )
    }
}

private struct ModeButton: View {
    let mode: SidebarMode
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: mode.symbol)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(foreground)
                .frame(maxWidth: .infinity, minHeight: 22)
                .background(
                    RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                        .fill(selected ? Color.canvas1.opacity(0.85) : Color.clear)
                )
        }
        .buttonStyle(.plain)
        .help(mode.enabled ? mode.rawValue.capitalized : "\(mode.rawValue.capitalized) — \(mode.disabledTooltip)")
        .opacity(mode.enabled ? 1 : 0.45)
        .animation(.covenTabSwitch, value: selected)
    }

    private var foreground: Color {
        selected ? Color.ink0 : Color.ink2
    }
}

// MARK: - Sidebar action row

private struct SidebarActionRow: View {
    let symbol: String
    let label: String
    let shortcut: String?
    var disabledTooltip: String? = nil
    var action: (() -> Void)? = nil

    @State private var hovering = false

    var body: some View {
        Button(action: { action?() }) {
            HStack(spacing: Spacing.s8) {
                Image(systemName: symbol)
                    .font(.system(size: 12, weight: .medium))
                    .frame(width: 18)
                Text(label)
                    .font(.covenBody)
                    .lineLimit(1)
                Spacer(minLength: Spacing.s8)
                if let shortcut {
                    Text(shortcut)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.ink2)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, Spacing.s8)
            .padding(.vertical, Spacing.s8)
            .foregroundStyle(disabledTooltip == nil ? Color.ink0 : Color.ink2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                    .fill(hovering && disabledTooltip == nil ? Color.canvas3.opacity(0.5) : Color.clear)
            )
        }
        .buttonStyle(.plain)
        .disabled(disabledTooltip != nil)
        .opacity(disabledTooltip == nil ? 1 : 0.55)
        .help(disabledTooltip ?? label)
        .onHover { hovering = $0 }
        .animation(.covenHover, value: hovering)
    }
}

// MARK: - Pinned + Recents sections

private struct PinnedSection: View {
    let projects: [Project]
    @Binding var selectedID: PersistentIdentifier?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            SectionHeader(title: "Pinned")
                .padding(.horizontal, Spacing.s8)
            if projects.isEmpty {
                EmptyHint(text: "Drag a project here to pin")
                    .padding(.horizontal, Spacing.s8)
            } else {
                ForEach(projects) { project in
                    ProjectRow(project: project, selectedID: $selectedID)
                }
            }
        }
    }
}

private struct RecentsSection: View {
    let projects: [Project]
    @Binding var selectedID: PersistentIdentifier?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            SectionHeader(title: "Recents")
                .padding(.horizontal, Spacing.s8)
            if projects.isEmpty {
                EmptyProjectsHint()
                    .padding(.horizontal, Spacing.s8)
            } else {
                ForEach(projects) { project in
                    ProjectRow(project: project, selectedID: $selectedID)
                }
            }
        }
    }
}

private struct SectionHeader: View {
    let title: String
    var body: some View {
        Text(title.uppercased())
            .font(.covenCaption)
            .tracking(0.6)
            .foregroundStyle(Color.ink2)
            .padding(.bottom, 4)
    }
}

private struct EmptyHint: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.covenLabel)
            .foregroundStyle(Color.ink2)
            .padding(.vertical, Spacing.s8)
            .padding(.horizontal, Spacing.s8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                    .strokeBorder(Color.ink3.opacity(0.25), style: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
            )
    }
}

private struct EmptyProjectsHint: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            Image(systemName: "folder.badge.plus")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.ink1)
                .frame(width: 28, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                        .strokeBorder(Color.ink3.opacity(0.5), lineWidth: 0.6)
                )

            Text("No projects yet")
                .font(.covenBody)
                .foregroundStyle(Color.ink0)

            Text("Press ⌘N to add one. Coven will create a `.coven/` directory inside it.")
                .font(.covenLabel)
                .foregroundStyle(Color.ink2)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Spacing.s12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .fill(Color.canvas3.opacity(0.4))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(Color.ink3.opacity(0.22), lineWidth: 0.5)
        )
    }
}

/// Placeholder app mark — circumpunct (circle with a centered dot).
struct CovenAppMark: View {
    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(Color.covenAccent.opacity(0.9), lineWidth: 1.4)
            Circle()
                .fill(Color.covenAccent)
                .frame(width: 5, height: 5)
        }
    }
}
