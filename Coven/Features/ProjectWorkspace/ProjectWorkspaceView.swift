import SwiftUI

struct ProjectWorkspaceView: View {
    var body: some View {
        VStack(spacing: 0) {
            TabBarSlot()
                .frame(height: 44)

            Rectangle()
                .fill(Color.ink3.opacity(0.18))
                .frame(height: 0.5)

            WelcomeView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Rectangle()
                .fill(Color.ink3.opacity(0.18))
                .frame(height: 0.5)

            CommandBarSlot()
                .frame(height: 44)
        }
        .background(.clear)
    }
}

private struct TabBarSlot: View {
    var body: some View {
        HStack(spacing: Spacing.s8) { Spacer() }
            .padding(.horizontal, Spacing.s16)
    }
}

private struct CommandBarSlot: View {
    var body: some View {
        HStack(spacing: Spacing.s8) { Spacer() }
            .padding(.horizontal, Spacing.s16)
    }
}
