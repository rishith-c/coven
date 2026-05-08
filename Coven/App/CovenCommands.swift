import SwiftUI

struct CovenCommands: Commands {
    @FocusedValue(\.covenActions) var actions

    var body: some Commands {
        CommandGroup(after: .newItem) {
            Button("New Agent Session") {
                actions?.newSession()
            }
            .keyboardShortcut("t", modifiers: .command)

            Button("Close Tab") {
                actions?.closeTab()
            }
            .keyboardShortcut("w", modifiers: .command)

            Divider()
        }

        CommandGroup(after: .toolbar) {
            Button("Toggle Inbox") {
                actions?.toggleInbox()
            }
            .keyboardShortcut("i", modifiers: [.command, .shift])

            Button("Toggle Doc Chat") {
                actions?.toggleDocChat()
            }
            .keyboardShortcut("/", modifiers: .command)

            Button("Toggle Context Panel") {
                actions?.toggleContext()
            }

            Button("Toggle Sidebar") {
                actions?.toggleSidebar()
            }
            .keyboardShortcut("\\", modifiers: .command)

            Divider()

            Button("Next Tab") {
                actions?.nextTab()
            }
            .keyboardShortcut("]", modifiers: [.command, .shift])

            Button("Previous Tab") {
                actions?.prevTab()
            }
            .keyboardShortcut("[", modifiers: [.command, .shift])

            Divider()

            ForEach(1...9, id: \.self) { n in
                Button("Tab \(n)") {
                    actions?.switchToTab(n - 1)
                }
                .keyboardShortcut(KeyEquivalent(Character("\(n)")), modifiers: .command)
            }
        }

        CommandGroup(after: .help) {
            Button("Show Diagnostics") {
                actions?.showDiagnostics()
            }
            .keyboardShortcut("l", modifiers: [.command, .option, .shift])
        }
    }
}

// MARK: - Actions protocol

struct CovenActionValues {
    var newSession: () -> Void = {}
    var closeTab: () -> Void = {}
    var toggleInbox: () -> Void = {}
    var toggleDocChat: () -> Void = {}
    var toggleContext: () -> Void = {}
    var nextTab: () -> Void = {}
    var prevTab: () -> Void = {}
    var switchToTab: (Int) -> Void = { _ in }
    var showDiagnostics: () -> Void = {}
    var toggleSidebar: () -> Void = {}
}

struct CovenActionsKey: FocusedValueKey {
    typealias Value = CovenActionValues
}

extension FocusedValues {
    var covenActions: CovenActionValues? {
        get { self[CovenActionsKey.self] }
        set { self[CovenActionsKey.self] = newValue }
    }
}
