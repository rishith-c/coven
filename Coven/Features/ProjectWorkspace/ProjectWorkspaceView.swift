import SwiftUI
import SwiftData

struct ProjectWorkspaceView: View {
    @Bindable var project: Project

    var body: some View {
        VStack(spacing: 0) {
            TabBarSlot()
                .frame(height: 44)

            Rectangle()
                .fill(Color.ink3.opacity(0.18))
                .frame(height: 0.5)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: Spacing.s24) {
                    header
                    sessionsSection
                }
                .padding(.horizontal, Spacing.s24)
                .padding(.top, Spacing.s32)
                .padding(.bottom, Spacing.s32)
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Rectangle()
                .fill(Color.ink3.opacity(0.18))
                .frame(height: 0.5)

            CommandBarSlot()
                .frame(height: 44)
        }
        .background(.clear)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Text(project.name)
                .font(.system(.largeTitle, design: .rounded, weight: .semibold))
                .foregroundStyle(Color.ink0)
            Text(project.rootPath)
                .font(.covenLabel)
                .foregroundStyle(Color.ink2)
                .truncationMode(.middle)
                .lineLimit(1)
        }
    }

    private var sessionsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s12) {
            HStack {
                Text("Sessions")
                    .font(.system(.title3, design: .default, weight: .semibold))
                    .foregroundStyle(Color.ink0)
                Spacer()
            }
            EmptySessionsView()
        }
    }
}

private struct EmptySessionsView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            Text("No agent sessions yet.")
                .font(.covenBody)
                .foregroundStyle(Color.ink1)
            Text("Click the + tab above to start one.")
                .font(.covenLabel)
                .foregroundStyle(Color.ink2)
        }
        .padding(Spacing.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(Color.ink3.opacity(0.25), style: StrokeStyle(lineWidth: 0.5, dash: [4, 4]))
        )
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
