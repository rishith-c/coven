import SwiftUI

struct WelcomeView: View {
    var body: some View {
        VStack(spacing: Spacing.s16) {
            Spacer()

            CovenAppMark()
                .frame(width: 36, height: 36)
                .opacity(0.85)

            VStack(spacing: Spacing.s8) {
                Text("Welcome to Coven")
                    .font(.covenDisplay)
                    .foregroundStyle(Color.ink0)

                Text("Create your first project to begin.")
                    .font(.covenBody)
                    .foregroundStyle(Color.ink1)
            }

            HintRow()
                .padding(.top, Spacing.s24)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct HintRow: View {
    var body: some View {
        HStack(spacing: Spacing.s8) {
            ShortcutChip(symbol: "command", label: "N")
            Text("New project")
                .font(.covenLabel)
                .foregroundStyle(Color.ink2)
        }
        .opacity(0.85)
    }
}

private struct ShortcutChip: View {
    let symbol: String
    let label: String

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: .semibold))
            Text(label)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
        }
        .foregroundStyle(Color.ink1)
        .padding(.horizontal, Spacing.s8)
        .padding(.vertical, 3)
        .background(
            RoundedRectangle(cornerRadius: Radius.chip, style: .continuous)
                .fill(Color.canvas3.opacity(0.7))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.chip, style: .continuous)
                .strokeBorder(Color.ink3.opacity(0.4), lineWidth: 0.5)
        )
    }
}
