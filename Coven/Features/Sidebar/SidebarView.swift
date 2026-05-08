import SwiftUI

struct SidebarView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.top, Spacing.s32)
                .padding(.horizontal, Spacing.s16)
                .padding(.bottom, Spacing.s24)

            sectionLabel("Projects")
                .padding(.horizontal, Spacing.s16)
                .padding(.bottom, Spacing.s8)

            EmptyProjectsCard()
                .padding(.horizontal, Spacing.s12)

            Spacer(minLength: 0)

            footer
                .padding(.horizontal, Spacing.s16)
                .padding(.bottom, Spacing.s16)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .covenSidebar()
    }

    // MARK: - Subviews

    private var header: some View {
        HStack(spacing: Spacing.s8) {
            CovenAppMark()
                .frame(width: 22, height: 22)
            Text("Coven")
                .font(.covenDisplay)
                .foregroundStyle(Color.ink0)
            Spacer()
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

    private func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.covenCaption)
            .tracking(0.6)
            .foregroundStyle(Color.ink2)
    }
}

private struct EmptyProjectsCard: View {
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

            Text("Create one to spawn agent sessions side by side.")
                .font(.covenLabel)
                .foregroundStyle(Color.ink2)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Spacing.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .fill(Color.canvas3.opacity(0.45))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(Color.ink3.opacity(0.25), lineWidth: 0.5)
        )
    }
}

/// Placeholder app mark — circumpunct (circle with a centered dot).
/// Reads as "many agents converging on one point." See docs/DECISIONS.md.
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
