import SwiftUI

struct RootView: View {
    @State private var sidebarVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $sidebarVisibility) {
            SidebarView()
                .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 320)
                .toolbar(removing: .sidebarToggle)
        } detail: {
            ProjectWorkspaceView()
        }
        .navigationSplitViewStyle(.balanced)
        .scrollContentBackground(.hidden)
        .containerBackground(for: .window) {
            WindowChassis()
        }
        .covenWindow { window in
            window.isOpaque = false
            window.backgroundColor = .clear
            window.titlebarAppearsTransparent = true
            window.styleMask.insert(.fullSizeContentView)
            window.hasShadow = true
            window.invalidateShadow()
        }
    }
}

/// The ambient aerogel chassis behind everything. Translucent silver — lets the
/// desktop bleed through while preserving enough contrast for white text.
private struct WindowChassis: View {
    var body: some View {
        ZStack {
            // Apple's HUD material is the closest thing to "silver aerogel" — Arc uses something similar
            Rectangle().fill(.ultraThinMaterial)
            // A whisper of dark for text contrast on bright desktops
            Color.black.opacity(0.18)
            // Top-leading aerogel light scatter
            LinearGradient(
                colors: [
                    Color.white.opacity(0.06),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: UnitPoint(x: 0.5, y: 0.4)
            )
        }
        .ignoresSafeArea()
    }
}
