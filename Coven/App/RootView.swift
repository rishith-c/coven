import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Environment(ProjectStore.self) private var store

    @State private var sidebarVisibility: NavigationSplitViewVisibility = .all
    @State private var selectedProjectID: PersistentIdentifier? = nil

    var body: some View {
        @Bindable var store = store

        NavigationSplitView(columnVisibility: $sidebarVisibility) {
            SidebarView(selectedProjectID: $selectedProjectID)
                .navigationSplitViewColumnWidth(min: 260, ideal: 280, max: 340)
                .toolbar(removing: .sidebarToggle)
        } detail: {
            DetailContainer(selectedProjectID: selectedProjectID)
        }
        .navigationSplitViewStyle(.balanced)
        .containerBackground(for: .window) { WindowChassis() }
        .covenWindow { window in
            window.isOpaque = false
            window.backgroundColor = .clear
            window.titlebarAppearsTransparent = true
            window.styleMask.insert(.fullSizeContentView)
            window.hasShadow = true
            window.invalidateShadow()
        }
        .overlay {
            if store.isAddingProject {
                SettingUpOverlay()
                    .transition(.opacity)
            }
        }
        .animation(.covenModal, value: store.isAddingProject)
        .alert("Coven", isPresented: errorBinding) {
            Button("OK") { store.lastError = nil }
        } message: {
            Text(store.lastError ?? "")
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { store.lastError != nil },
            set: { if !$0 { store.lastError = nil } }
        )
    }
}

private struct DetailContainer: View {
    let selectedProjectID: PersistentIdentifier?

    @Query(sort: \Project.lastOpenedAt, order: .reverse)
    private var projects: [Project]

    var body: some View {
        if let id = selectedProjectID, let project = projects.first(where: { $0.persistentModelID == id }) {
            ProjectWorkspaceView(project: project)
        } else {
            WelcomeView()
        }
    }
}

/// The ambient aerogel chassis behind everything. Translucent silver — lets the
/// desktop bleed through while preserving enough contrast for white text.
private struct WindowChassis: View {
    var body: some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial)
            Color.black.opacity(0.18)
            LinearGradient(
                colors: [Color.white.opacity(0.06), Color.clear],
                startPoint: .topLeading,
                endPoint: UnitPoint(x: 0.5, y: 0.4)
            )
        }
        .ignoresSafeArea()
    }
}

private struct SettingUpOverlay: View {
    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: Spacing.s12) {
                ProgressView()
                    .controlSize(.small)
                    .tint(Color.ink0)
                Text("Setting up project…")
                    .font(.covenLabel)
                    .foregroundStyle(Color.ink1)
            }
            .padding(.horizontal, Spacing.s24)
            .padding(.vertical, Spacing.s16)
            .background {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .fill(.thinMaterial)
            }
            .overlay {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(Color.ink3.opacity(0.3), lineWidth: 0.5)
            }
        }
    }
}
