import SwiftUI
import SwiftData

@main
struct CovenApp: App {
    private let modelContainer: ModelContainer = {
        let schema = Schema([Project.self, AgentSession.self])
        let storeURL = URL.applicationSupportDirectory
            .appendingPathComponent("Coven", isDirectory: true)
            .appendingPathComponent("Coven.store", isDirectory: false)
        try? FileManager.default.createDirectory(
            at: storeURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let config = ModelConfiguration(schema: schema, url: storeURL)
        do {
            return try ModelContainer(for: schema, configurations: config)
        } catch {
            do {
                return try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            } catch {
                fatalError("SwiftData schema is invalid — cannot create even an in-memory container: \(error)")
            }
        }
    }()

    @State private var projectStore = ProjectStore()
    @State private var showOnboarding = !CovenSettings.onboardingComplete

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(projectStore)
                .preferredColorScheme(.dark)
                .frame(minWidth: 960, minHeight: 600)
                .sheet(isPresented: $showOnboarding) {
                    OnboardingView(
                        onComplete: { showOnboarding = false },
                        onAddProject: {
                            let store = projectStore
                            let context = modelContainer.mainContext
                            Task { @MainActor in
                                await store.pickAndAddProject(context: context)
                            }
                        }
                    )
                    .interactiveDismissDisabled()
                }
        }
        .modelContainer(modelContainer)
        .windowStyle(.hiddenTitleBar)
        .windowToolbarStyle(.unifiedCompact(showsTitle: false))
        .defaultSize(width: 1280, height: 800)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Project…") {
                    let store = projectStore
                    let context = modelContainer.mainContext
                    Task { @MainActor in
                        await store.pickAndAddProject(context: context)
                    }
                }
                .keyboardShortcut("n", modifiers: .command)
            }
            CovenCommands()
        }

        Settings {
            CovenSettingsView()
                .preferredColorScheme(.dark)
        }
    }
}
