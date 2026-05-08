import SwiftUI

struct CovenSettingsView: View {
    var body: some View {
        TabView {
            GeneralTab()
                .tabItem { Label("General", systemImage: "gearshape") }
            AgentsTab()
                .tabItem { Label("Agents", systemImage: "terminal") }
            SkillsTab()
                .tabItem { Label("Skills", systemImage: "sparkles") }
            NotificationsTab()
                .tabItem { Label("Notifications", systemImage: "bell") }
            AboutTab()
                .tabItem { Label("About", systemImage: "info.circle") }
        }
        .frame(width: 480, height: 400)
    }
}

// MARK: - General

private struct GeneralTab: View {
    @State private var settings = CovenSettings.shared

    var body: some View {
        Form {
            Section("Worktree Location") {
                HStack {
                    Text(settings.worktreeLocation)
                        .font(.covenMono)
                        .foregroundStyle(Color.ink1)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer()
                    Button("Choose…") { chooseWorktreeDir() }
                }
            }

            Section("Startup") {
                Toggle("Open most recent project on launch", isOn: Bindable(settings).openRecentOnLaunch)

                Picker("Default agent:", selection: Bindable(settings).defaultAgent) {
                    ForEach(AgentKind.allCases) { kind in
                        Text(kind.displayName).tag(kind.rawValue)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func chooseWorktreeDir() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Select"
        if panel.runModal() == .OK, let url = panel.url {
            settings.worktreeLocation = url.path
        }
    }
}

// MARK: - Agents

private struct AgentsTab: View {
    @State private var detectedCLIs: [AgentKind: DetectedCLI?] = [:]

    var body: some View {
        Form {
            Section("Installed Agents") {
                ForEach(AgentKind.allCases) { kind in
                    let detected = detectedCLIs[kind] ?? nil
                    HStack {
                        Image(systemName: detected != nil ? "checkmark.circle.fill" : "xmark.circle")
                            .foregroundStyle(detected != nil ? Color.statusLive : Color.ink2)
                        VStack(alignment: .leading) {
                            Text(kind.displayName)
                                .font(.covenBody)
                            if let cli = detected {
                                Text("\(cli.path) \(cli.version ?? "")")
                                    .font(.covenLabel)
                                    .foregroundStyle(Color.ink2)
                            }
                        }
                        Spacer()
                    }
                }
            }

            Button("Refresh Detection") {
                Task { detectedCLIs = await CLIDetector.detectAll() }
            }
        }
        .formStyle(.grouped)
        .task { detectedCLIs = await CLIDetector.detectAll() }
    }
}

// MARK: - Skills

private struct SkillsTab: View {
    @State private var skillPackage = ""
    @State private var isInstalling = false
    @State private var installResult: String? = nil

    var body: some View {
        Form {
            Section("Installed Skills") {
                Text("Skills are installed per-project inside .claude/skills/")
                    .font(.covenLabel)
                    .foregroundStyle(Color.ink2)
                Text("Open a project and use the Context Panel to view its skills.")
                    .font(.covenLabel)
                    .foregroundStyle(Color.ink2)
            }

            Section("Install Skill (active project)") {
                HStack {
                    TextField("Package name (e.g. pbakaus/impeccable)", text: $skillPackage)
                        .font(.covenMono)
                        .textFieldStyle(.roundedBorder)
                    Button("Install") { installSkill() }
                        .disabled(skillPackage.isEmpty || isInstalling)
                }
                if let result = installResult {
                    Text(result)
                        .font(.covenLabel)
                        .foregroundStyle(result.hasPrefix("Installed") ? Color.statusLive : Color.statusError)
                }
            }
        }
        .formStyle(.grouped)
    }

    private func installSkill() {
        let pkg = skillPackage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !pkg.isEmpty else { return }
        isInstalling = true
        installResult = nil
        Task {
            let ok = await SkillInstaller.installThirdPartySkill(name: pkg, package: pkg, at: URL(fileURLWithPath: "."))
            isInstalling = false
            installResult = ok ? "Installed \(pkg)" : "Failed to install \(pkg)"
        }
    }
}

// MARK: - Notifications

private struct NotificationsTab: View {
    @State private var settings = CovenSettings.shared

    var body: some View {
        Form {
            Section("Alerts") {
                Toggle("Agent messages addressed to me", isOn: Bindable(settings).notifyOnAgentMessage)
                Toggle("Agent finished a task", isOn: Bindable(settings).notifyOnAgentFinished)
                Toggle("Agent errored", isOn: Bindable(settings).notifyOnAgentError)
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - About

private struct AboutTab: View {
    var body: some View {
        VStack(spacing: Spacing.s16) {
            CovenAppMark()
                .frame(width: 48, height: 48)
            Text("Coven")
                .font(.system(.title, design: .rounded, weight: .semibold))
                .foregroundStyle(Color.ink0)
            Text("v1.0.0 (build 1)")
                .font(.covenLabel)
                .foregroundStyle(Color.ink2)
            Text("Multi-agent workspace for AI coding assistants")
                .font(.covenBody)
                .foregroundStyle(Color.ink1)

            VStack(alignment: .leading, spacing: Spacing.s4) {
                Text("Credits:")
                    .font(.covenLabel)
                    .foregroundStyle(Color.ink2)
                Text("SwiftTerm (PTY hosting) · Anthropic / Claude Code")
                    .font(.covenLabel)
                    .foregroundStyle(Color.ink2)
                Text("Impeccable · Emil Kowalski's design-eng skill")
                    .font(.covenLabel)
                    .foregroundStyle(Color.ink2)
                Text("Conductor (architectural inspiration) · macOS Tahoe")
                    .font(.covenLabel)
                    .foregroundStyle(Color.ink2)
            }
            Spacer()
        }
        .padding(Spacing.s32)
        .frame(maxWidth: .infinity)
    }
}
