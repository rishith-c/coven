import Foundation

@MainActor
@Observable
final class CovenSettings {
    static let shared = CovenSettings()

    var worktreeLocation: String {
        didSet { UserDefaults.standard.set(worktreeLocation, forKey: "worktreeLocation") }
    }
    var notifyOnAgentMessage: Bool {
        didSet { UserDefaults.standard.set(notifyOnAgentMessage, forKey: "notifyOnAgentMessage") }
    }
    var openRecentOnLaunch: Bool {
        didSet { UserDefaults.standard.set(openRecentOnLaunch, forKey: "openRecentOnLaunch") }
    }
    var defaultAgent: String {
        didSet { UserDefaults.standard.set(defaultAgent, forKey: "defaultAgent") }
    }
    var notifyOnAgentFinished: Bool {
        didSet { UserDefaults.standard.set(notifyOnAgentFinished, forKey: "notifyOnAgentFinished") }
    }
    var notifyOnAgentError: Bool {
        didSet { UserDefaults.standard.set(notifyOnAgentError, forKey: "notifyOnAgentError") }
    }

    private init() {
        let defaults = UserDefaults.standard
        let defaultPath = URL.applicationSupportDirectory
            .appendingPathComponent("Coven/Worktrees", isDirectory: true).path
        self.worktreeLocation = defaults.string(forKey: "worktreeLocation") ?? defaultPath
        self.notifyOnAgentMessage = defaults.object(forKey: "notifyOnAgentMessage") as? Bool ?? true
        self.openRecentOnLaunch = defaults.object(forKey: "openRecentOnLaunch") as? Bool ?? false
        self.defaultAgent = defaults.string(forKey: "defaultAgent") ?? AgentKind.claude.rawValue
        self.notifyOnAgentFinished = defaults.object(forKey: "notifyOnAgentFinished") as? Bool ?? true
        self.notifyOnAgentError = defaults.object(forKey: "notifyOnAgentError") as? Bool ?? true
    }

    static var onboardingComplete: Bool {
        get { FileManager.default.fileExists(atPath: onboardingFlagPath) }
        set {
            if newValue {
                FileManager.default.createFile(atPath: onboardingFlagPath, contents: nil)
            } else {
                try? FileManager.default.removeItem(atPath: onboardingFlagPath)
            }
        }
    }

    private static var onboardingFlagPath: String {
        URL.applicationSupportDirectory
            .appendingPathComponent("Coven/onboarding-complete").path
    }
}
