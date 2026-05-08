import SwiftUI

struct DiffSheet: View {
    let sessionName: String
    let diffText: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Diff vs main — \(sessionName)")
                    .font(.system(.headline, design: .default, weight: .semibold))
                    .foregroundStyle(Color.ink0)
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(Spacing.s16)

            Rectangle().fill(Color.ink3.opacity(0.18)).frame(height: 0.5)

            if diffText.isEmpty {
                VStack(spacing: Spacing.s8) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 24, weight: .light))
                        .foregroundStyle(Color.ink2)
                    Text("No changes from main")
                        .font(.covenBody)
                        .foregroundStyle(Color.ink1)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    Text(diffText)
                        .font(.covenMono)
                        .foregroundStyle(Color.ink0)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Spacing.s16)
                }
            }
        }
        .frame(minWidth: 600, minHeight: 400)
        .background(Color.canvas2)
    }
}
