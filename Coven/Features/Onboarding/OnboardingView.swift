import SwiftUI

struct OnboardingView: View {
    let onComplete: () -> Void
    let onAddProject: () -> Void

    @State private var currentSlide = 0
    @State private var detectedCLIs: [AgentKind: DetectedCLI?] = [:]
    @State private var settings = CovenSettings.shared

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $currentSlide) {
                WelcomeSlide(onContinue: { currentSlide = 1 })
                    .tag(0)
                CLIDetectionSlide(detectedCLIs: detectedCLIs, onRefresh: refreshCLIs, onContinue: { currentSlide = 2 })
                    .tag(1)
                DefaultsSlide(settings: settings, onContinue: { currentSlide = 3 })
                    .tag(2)
                FinalSlide(onAddProject: {
                    CovenSettings.onboardingComplete = true
                    onAddProject()
                    onComplete()
                }, onSkip: {
                    CovenSettings.onboardingComplete = true
                    onComplete()
                })
                    .tag(3)
            }
            .tabViewStyle(.automatic)

            HStack(spacing: Spacing.s4) {
                ForEach(0..<4, id: \.self) { i in
                    Circle()
                        .fill(i == currentSlide ? Color.covenAccent : Color.ink3)
                        .frame(width: 6, height: 6)
                }
            }
            .padding(.bottom, Spacing.s24)
        }
        .frame(width: 520, height: 440)
        .background(Color.canvas2)
        .task { await refreshCLIs() }
    }

    private func refreshCLIs() async {
        detectedCLIs = await CLIDetector.detectAll()
    }
}

// MARK: - Slides

private struct WelcomeSlide: View {
    let onContinue: () -> Void
    var body: some View {
        VStack(spacing: Spacing.s24) {
            Spacer()
            CovenAppMark()
                .frame(width: 48, height: 48)
            Text("Welcome to Coven")
                .font(.system(.largeTitle, design: .rounded, weight: .semibold))
                .foregroundStyle(Color.ink0)
            Text("Run multiple AI coding agents on one project,\nwith shared context and isolated worktrees.")
                .font(.covenBody)
                .foregroundStyle(Color.ink1)
                .multilineTextAlignment(.center)
            Spacer()
            Button("Set me up", action: onContinue)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            Spacer()
        }
        .padding(Spacing.s32)
    }
}

private struct CLIDetectionSlide: View {
    let detectedCLIs: [AgentKind: DetectedCLI?]
    let onRefresh: () async -> Void
    let onContinue: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s16) {
            Spacer()
            Text("Detected agents")
                .font(.system(.title2, design: .rounded, weight: .semibold))
                .foregroundStyle(Color.ink0)

            ForEach(AgentKind.allCases) { kind in
                HStack(spacing: Spacing.s8) {
                    let detected = detectedCLIs[kind] ?? nil
                    Image(systemName: detected != nil ? "checkmark.circle.fill" : "xmark.circle")
                        .foregroundStyle(detected != nil ? Color.statusLive : Color.statusError)
                        .font(.system(size: 16))

                    VStack(alignment: .leading) {
                        Text(kind.displayName)
                            .font(.covenBody)
                            .foregroundStyle(Color.ink0)
                        if let cli = detected {
                            Text(cli.version ?? cli.path)
                                .font(.covenLabel)
                                .foregroundStyle(Color.ink2)
                        } else {
                            Text(kind.installHint)
                                .font(.covenMono)
                                .foregroundStyle(Color.ink2)
                                .textSelection(.enabled)
                        }
                    }
                    Spacer()
                }
            }

            Text("You only need one to get started.")
                .font(.covenLabel)
                .foregroundStyle(Color.ink2)

            Spacer()
            HStack {
                Button("Refresh") { Task { await onRefresh() } }
                    .buttonStyle(.bordered)
                Spacer()
                Button("Continue", action: onContinue)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(Spacing.s32)
    }
}

private struct DefaultsSlide: View {
    @Bindable var settings: CovenSettings

    let onContinue: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s16) {
            Spacer()
            Text("Preferences")
                .font(.system(.title2, design: .rounded, weight: .semibold))
                .foregroundStyle(Color.ink0)

            HStack {
                Text("Worktree location:")
                    .font(.covenBody)
                    .foregroundStyle(Color.ink1)
                Text(settings.worktreeLocation)
                    .font(.covenMono)
                    .foregroundStyle(Color.ink2)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Toggle("Notify when an agent messages me", isOn: $settings.notifyOnAgentMessage)
                .font(.covenBody)
                .foregroundStyle(Color.ink0)

            Toggle("Open most recent project on launch", isOn: $settings.openRecentOnLaunch)
                .font(.covenBody)
                .foregroundStyle(Color.ink0)

            Spacer()
            HStack {
                Spacer()
                Button("Continue", action: onContinue)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(Spacing.s32)
    }
}

private struct FinalSlide: View {
    let onAddProject: () -> Void
    let onSkip: () -> Void

    var body: some View {
        VStack(spacing: Spacing.s24) {
            Spacer()
            Image(systemName: "checkmark.circle")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(Color.statusLive)
            Text("You're all set")
                .font(.system(.title2, design: .rounded, weight: .semibold))
                .foregroundStyle(Color.ink0)
            Text("Add your first project to get started.")
                .font(.covenBody)
                .foregroundStyle(Color.ink1)
            Spacer()
            VStack(spacing: Spacing.s8) {
                Button("Add a project", action: onAddProject)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                Button("I'll do this later", action: onSkip)
                    .buttonStyle(.plain)
                    .font(.covenLabel)
                    .foregroundStyle(Color.ink2)
            }
            Spacer()
        }
        .padding(Spacing.s32)
    }
}
