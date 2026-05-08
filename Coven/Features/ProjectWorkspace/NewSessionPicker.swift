import SwiftUI

struct NewSessionPicker: View {
    let detectedCLIs: [AgentKind: DetectedCLI?]
    let branches: [String]
    let onStart: (AgentKind, String, String, Bool) -> Void
    let onDismiss: () -> Void

    @State private var selectedKind: AgentKind? = nil
    @State private var branchFrom: String = "HEAD"
    @State private var sessionName: String = ""
    @State private var loadContext: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s16) {
            Text("Start a new agent session")
                .font(.system(.headline, design: .default, weight: .semibold))
                .foregroundStyle(Color.ink0)

            agentGrid

            VStack(alignment: .leading, spacing: Spacing.s8) {
                HStack {
                    Text("Branch from:")
                        .font(.covenLabel)
                        .foregroundStyle(Color.ink1)
                    Picker("", selection: $branchFrom) {
                        Text("HEAD").tag("HEAD")
                        ForEach(branches, id: \.self) { branch in
                            Text(branch).tag(branch)
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: 160)
                }

                HStack {
                    Text("Name:")
                        .font(.covenLabel)
                        .foregroundStyle(Color.ink1)
                    TextField("Optional", text: $sessionName)
                        .textFieldStyle(.plain)
                        .font(.covenBody)
                        .foregroundStyle(Color.ink0)
                        .padding(.horizontal, Spacing.s8)
                        .padding(.vertical, Spacing.s4)
                        .background(
                            RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                                .fill(Color.canvas3.opacity(0.4))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                                .strokeBorder(Color.ink3.opacity(0.25), lineWidth: 0.5)
                        )
                }
            }

            Toggle("Load Coven context", isOn: $loadContext)
                .toggleStyle(.checkbox)
                .font(.covenLabel)
                .foregroundStyle(Color.ink1)

            Button(action: startSession) {
                Text("Start session")
                    .font(.system(.body, design: .default, weight: .medium))
                    .foregroundStyle(selectedKind != nil ? Color.ink0 : Color.ink2)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Spacing.s8)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                            .fill(selectedKind != nil ? Color.covenAccent.opacity(0.3) : Color.canvas3.opacity(0.4))
                    )
            }
            .buttonStyle(.plain)
            .disabled(selectedKind == nil)
        }
        .padding(Spacing.s16)
        .frame(width: 320)
        .background(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .fill(Color.canvas2.opacity(0.92))
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(Color.ink3.opacity(0.3), lineWidth: 0.5)
        )
    }

    // MARK: - Agent grid

    private var agentGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.s8) {
            ForEach(AgentKind.allCases) { kind in
                AgentPickerCard(
                    kind: kind,
                    isSelected: selectedKind == kind,
                    isAvailable: isAvailable(kind),
                    onSelect: { selectedKind = kind }
                )
            }
        }
    }

    private func isAvailable(_ kind: AgentKind) -> Bool {
        guard let detected = detectedCLIs[kind] else { return false }
        return detected != nil
    }

    private func startSession() {
        guard let kind = selectedKind else { return }
        let name = sessionName.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = name.isEmpty ? "\(kind.displayName) · session-\(UUID().uuidString.prefix(8))" : name
        onStart(kind, finalName, branchFrom, loadContext)
    }
}

// MARK: - Agent card

private struct AgentPickerCard: View {
    let kind: AgentKind
    let isSelected: Bool
    let isAvailable: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: { if isAvailable { onSelect() } }) {
            VStack(spacing: Spacing.s4) {
                Image(systemName: kind.icon)
                    .font(.system(size: 18, weight: .medium))
                Text(kind.displayName)
                    .font(.covenLabel)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.s12)
            .foregroundStyle(isAvailable ? (isSelected ? Color.ink0 : Color.ink1) : Color.ink2)
            .background(
                RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                    .fill(isSelected ? Color.covenAccent.opacity(0.25) : Color.canvas3.opacity(0.4))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                    .strokeBorder(isSelected ? Color.covenAccent.opacity(0.6) : Color.ink3.opacity(0.25), lineWidth: isSelected ? 1 : 0.5)
            )
        }
        .buttonStyle(.plain)
        .disabled(!isAvailable)
        .opacity(isAvailable ? 1 : 0.5)
        .help(isAvailable ? kind.displayName : kind.installHint)
        .animation(.covenHover, value: isSelected)
    }
}
