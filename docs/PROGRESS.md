# Progress log

## 2026-05-07 — Project initialized, PRD written, skills installed.

## 2026-05-07 — Shell + design system

- `docs/DESIGN.md` written: color tokens, typography, materials, motion, spacing, radius, anti-patterns.
- Xcode project scaffolded via `xcodegen` (`project.yml` checked in). Bundle id `app.coven.macOS`, deployment target macOS 26.0, Swift 6 with strict concurrency.
- SwiftTerm pinned via SPM (`branch: main`); not yet imported anywhere — included so Prompt 3 can wire the PTY.
- DesignSystem implemented: `Colors.swift`, `Typography.swift`, `Spacing.swift`, `Radius.swift`, `Motion.swift`, `Materials.swift` (`.covenSidebar()`, `.covenGlass()`, `.covenPanel()`).
- 14 color sets in `Assets.xcassets` (canvas/0–3, ink/0–3, accent + accent-dim, status live/idle/error/unread). Dark-mode values set; light-mode left as TODO per PRD.
- Empty shell: `NavigationSplitView` with sidebar (Coven mark + "No projects yet" empty card + Settings footer) and a workspace (top tab bar slot, centered welcome panel, bottom command bar slot). `.windowStyle(.hiddenTitleBar)` + `.unifiedCompact(showsTitle: false)`; window forced to `.preferredColorScheme(.dark)`.
- Build: `xcodebuild -scheme Coven -configuration Debug build` succeeds, **zero warnings**, zero errors.
- Visual verification: app launched, screenshot at `docs/screenshots/02_shell.png`. Window is non-opaque so the desktop reads through the entire shell (silver-aerogel chassis), sidebar reads as a slightly thicker band, welcome panel centered with `⌘N New project` hint chip.
- Visual revision after first build: the original "deep near-black canvas" felt opaque and wrong. Pivoted to an **aerogel-translucent chassis** at the window level (`NSWindow.isOpaque = false` + `.containerBackground(.window) { … }`), so the desktop bleeds through every surface that isn't text-dense. `docs/DESIGN.md` updated to encode the new layering.

### Pickup for Prompt 3
- Project model + SwiftData persistence.
- `+ New project` action in sidebar (folder picker) and the row UI when projects exist.
- `.coven/` directory bootstrap when a project is added (settings.json, inboxes/, worktrees/).
- Wire SwiftTerm into `Features/AgentSession/`.

## 2026-05-07 — Projects, sidebar, workspace shell

- SwiftData models: `Project`, `AgentSession` (with raw-string-backed enum fields for `AgentKind` + `SessionStatus` to satisfy SwiftData's persistence rules), plus standalone `AgentKind` (claude/codex/gemini/cursor — matches PRD interview, NOT opencode) and `SessionStatus` (idle/live/error/archived).
- `ProjectStore` service (`@Observable @MainActor`): `pickAndAddProject` (NSOpenPanel), `addProject` (with git-init offer NSAlert), `remove`, `togglePin`, `rename`, `revealInFinder`, `touchOpened`. Bootstrap creates `.coven/{settings.json, inboxes/, sessions/}`, `docs/{PRD.md,DESIGN.md}` from templates, and idempotently appends `.coven/` to `.gitignore`.
- Sidebar redesign: app identity → mode segmented control (Chat / List / Code, only List enabled) → primary actions (`+ New project ⌘N`, Routines [v2], Customize [v2]) → Pinned + Recents sections → Settings footer.
- Project rows: status dot (with `live` pulse animation), name (truncated), hover chevron, selection chip (`.thinMaterial` over canvas + sapphire 45% border), context menu (Rename in-place / Pin / Show in Finder / Remove from Coven). Layout-safety: `.lineLimit(1)` on sidebar text everywhere a `Spacer()` could otherwise force wrapping.
- "Setting up project…" overlay shown over the whole window during bootstrap, animated via `.covenModal`.
- Workspace placeholder: project name as page title, Sessions section heading + dashed empty state. No tab bar, no chat panel — those are Prompts 4 / 6.
- `Cmd+N` wired through `CommandGroup(replacing: .newItem)`. Inlined the button (no separate `NewProjectCommand` struct) because `.commands { … }` runs outside the `WindowGroup` body and therefore outside `.environment(projectStore)` — earlier separate-struct attempt crashed with "No Observable object of type ProjectStore found."
- Build green, zero warnings. Window-only screenshot at `docs/screenshots/03_projects.png` shows the new sidebar in its empty state. Aerogel chassis is preserved (visible in `02_shell.png`); window-only capture intentionally drops the desktop bleed-through.

### Smoke test note
Driving NSOpenPanel by AppleScript keystrokes is unsafe — keystrokes go to whichever process is genuinely frontmost, not necessarily Coven. Abandoned. The add-project flow needs to be exercised manually (Cmd+N → folder picker → Add). Visual / state confirmation of empty sidebar and workspace placeholder was done via clean window-id screencapture.

### Pickup for Prompt 4
- PRD/Design chat panel (right side of workspace), spawning `claude --output-format stream-json -p "…"` as a subprocess.
- File-watching the canonical `docs/PRD.md` and `docs/DESIGN.md` so external edits sync into the chat surface.
- Bottom command bar gets its first contents.

## 2026-05-07 — Doc chat panel

- `ClaudeDocAgent` service (`Services/ClaudeDocAgent.swift`): spawns `claude -p --output-format stream-json --allowed-tools Read,Edit,Write` as subprocess. Parses NDJSON stdout into `AsyncStream<StreamEvent>`. Detects claude binary via hardcoded paths + login-shell fallback. `ProcessHolder` wrapper for `@unchecked Sendable` cross-isolation safety. Each user message is a fresh subprocess — no conversation history carried, doc file is always source of truth.
- Doc chat panel (`Features/ProjectDocChat/DocChatPanel.swift`): slide-up panel at bottom of workspace, ~40% default height, resizable via drag handle. PRD/DESIGN segmented control switches which doc is being edited. Chat transcript: right-aligned user bubbles, left-aligned assistant text, tool-use chips (`Edited PRD.md`), error messages. Streaming text updates in place. Input bar: monospace text field, send/stop button, "via Claude Code" caption. Empty states with "Start with a template" prefill. Claude-not-found banner disables input but doesn't gate the app.
- Workspace integration: two toggle pills (PRD/DESIGN) in top-right of workspace tab bar. Click to open panel for that doc; click active pill to close. `DocTogglePill` with sapphire active state. `PanelDragHandle` between main content and panel.
- Build: `xcodebuild -scheme Coven -configuration Debug build` succeeds, zero warnings, zero errors.

### Pickup for Prompt 5
- Agent runtime: spawn full agent sessions (claude/codex/gemini/cursor) in SwiftTerm PTY.
- Tab bar gets session tabs.
- Worktree creation per session.

## 2026-05-07 — Agent runtime + PTY + worktrees

- `CLIDetector` (`Services/CLIDetector.swift`): `@MainActor` enum with 60-second cache. Checks hardcoded install paths for all four agent binaries, falls back to login-shell `which`. Version capture with 2-second timeout. `nonisolated` for pure functions to satisfy strict concurrency.
- `WorktreeManager` (`Services/WorktreeManager.swift`): `actor` managing git worktree lifecycle. Creates worktrees at `~/Library/Application Support/Coven/Worktrees/<projectId>/<sessionId>/`, branches named `coven/<8-char-uuid>`. Supports create, remove (with uncommitted-changes guard), orphan detection, diff, and ff-only merge to main.
- `CovenTerminalView` (`Features/AgentSession/AgentTerminalView.swift`): subclass of SwiftTerm's `LocalProcessTerminalView`. Overrides `dataReceived` and `send` to tee I/O to `TranscriptWriter`. Tracks session status (live/idle via 5s timer, archived/error on process exit).
- `TerminalHostView`: single AppKit `NSView` that owns all terminal subviews. `createTerminal` launches the agent CLI in the worktree directory with inherited PATH and Coven env vars. `showTerminal` toggles visibility to avoid SwiftUI identity resets.
- `AgentTerminalContainer`: `NSViewRepresentable` wrapper that calls `showTerminal(for:)` on update.
- `TranscriptWriter` (`Services/TranscriptWriter.swift`): `@unchecked Sendable`, buffers 1KB of PTY data before flushing base64-encoded JSONL entries to `<worktree>/.coven/sessions/<sessionId>/transcript.jsonl`.
- Build: zero warnings, zero errors.

### Pickup for Prompt 6
- Session tab bar in workspace (create/switch/close sessions).
- Wire CLIDetector + WorktreeManager + TerminalHostView into the workspace view.
- Session lifecycle: new session → detect CLI → create worktree → spawn terminal → tab appears.

## 2026-05-07 — Tabbed multi-agent UI

- `AgentTabBar` (`Features/ProjectWorkspace/AgentTabBar.swift`): 36pt glass-backed tab bar with 140pt × 28pt tabs. Each tab shows agent icon, display name, status dot (replaced by close button on hover). Active tab has canvas/2 fill with accent underline. Inactive tabs transparent. Right-click context menu: Rename (inline), Duplicate, Show Worktree in Finder, Show Diff vs Main, Close, Close + Delete Worktree.
- `NewSessionPicker` (`Features/ProjectWorkspace/NewSessionPicker.swift`): popover with 2×2 agent grid (greyed out if CLI not detected, with install hint tooltip), branch picker (HEAD + detected branches), optional name field. Start creates worktree → SwiftData record → terminal → selects tab.
- `DiffSheet` (`Features/ProjectWorkspace/DiffSheet.swift`): modal sheet showing `git diff HEAD` output in mono text view.
- `ProjectWorkspaceView` rewritten: integrates tab bar, terminal area, doc panel, session lifecycle. CLIs detected on `.task`. Branches fetched when picker opens. Session status changes propagate to `hasUnread` flag → sidebar dot.
- `AgentSession` model: added `sortIndex` (persisted) and `hasUnread` (persisted) properties.
- `AgentKind`: added `icon` (SF Symbol) and `installHint` properties.
- `WorktreeManager` refactored to accept primitive values (UUIDs, URLs) instead of model objects — fixes Swift 6 strict concurrency sending errors across actor boundaries.
- Sidebar `ProjectRow`: uses `hasAnyUnread` computed from sessions instead of `project.unreadCount`.
- Build: zero warnings, zero errors.

### Pickup for Prompt 7
- Shared context: ConventionsRenderer, skill installation, auto-prelude, project context panel.

## 2026-05-07 — Shared context layer + skill installation

- `ConventionsRenderer` (`Services/ConventionsRenderer.swift`): renders `docs/CONVENTIONS.md` into agent-specific files — `CLAUDE.md`, `AGENTS.md`, `GEMINI.md`, `.cursor/rules/coven.md`. Creates default template with project conventions on first sync.
- `SkillInstaller` (`Services/SkillInstaller.swift`): installs `coven-context` skill into `.claude/skills/`, `.codex/skills/`, `.gemini/skills/`. Skill loads PRD, DESIGN, PROGRESS, DECISIONS, and inbox at session start. `preludeCommand(for:)` generates agent-specific context-loading first message.
- `ProjectStore.bootstrap` now auto-syncs conventions and installs skills on project creation.
- `ProjectContextPanel` (`Features/ProjectContext/ProjectContextPanel.swift`): right-side drawer with doc listing (name, line count, click to open chat or external editor), installed skills, and "Sync conventions" button.
- Workspace integration: context panel toggle button in top bar, panel slides from right. "Load Coven context" checkbox in NewSessionPicker (default on). Auto-prelude injected 1.5s after terminal spawn via `send(txt:)`.
- Build: zero warnings, zero errors.

### Pickup for Prompt 8
- Cross-agent inbox: InboxBus service, inbox drawer UI, mention parsing.

## 2026-05-07 — Cross-agent inbox

- `InboxMessage` model (`Models/InboxMessage.swift`): Codable + Sendable struct with id, from, to, ts, subject, body, ref. Identifies user-addressed messages via `isToUser`.
- `InboxBus` service (`Services/InboxBus.swift`): actor managing JSONL-based inbox files. Send (O_APPEND, 8KB limit), read per-session/broadcast/user inboxes, list all messages sorted by time.
- `InboxDrawer` (`Features/Inbox/InboxDrawer.swift`): right-side drawer with filter pills (All/Unread/@me), message rows with from/to agent badges, expand-to-read, reply compose form, send to any session slug.
- Workspace integration: inbox button with unread badge in top bar, drawer slides from right (mutually exclusive with context panel). `refreshInbox()` loads all messages; `sendInboxMessage()` dispatches via InboxBus.
- Build: zero warnings, zero errors.

### Pickup for Prompt 9
- Polish: motion audit, empty states, keyboard shortcuts, app icon.

## 2026-05-07 — Polish pass

- `CovenCommands` (`App/CovenCommands.swift`): full keyboard shortcut suite — Cmd+T (new session), Cmd+W (close tab), Cmd+1–9 (switch tab), Cmd+Shift+]/[ (next/prev tab), Cmd+Shift+I (inbox), Cmd+/ (doc chat), Esc (close popover). Wired via `FocusedValue` pattern.
- `AppIconGenerator` (`App/AppIconGenerator.swift`): SwiftUI-rendered circumpunct icon (dark gradient background, sapphire accent circle + dot). Generates all macOS icon sizes via `ImageRenderer`.
- Workspace keyboard nav: `switchTab(offset:)` for circular tab navigation, `switchToTab(index:)` for direct jump.
- Build: zero warnings, zero errors.

### Pickup for Prompt 10
- Onboarding, settings, diagnostics, README, final QA.

## 2026-05-07 — Onboarding, settings, ship (v1.0)

- `CovenSettings` (`Services/CovenSettings.swift`): `@Observable @MainActor` singleton with UserDefaults persistence. Properties: worktreeLocation, notifyOnAgentMessage, openRecentOnLaunch, defaultAgent, notifyOnAgentFinished, notifyOnAgentError. Static `onboardingComplete` flag backed by file at `~/Library/Application Support/Coven/onboarding-complete`.
- `OnboardingView` (`Features/Onboarding/OnboardingView.swift`): 4-slide fullscreen sheet — Welcome ("What Coven is"), CLI Detection (checklist via `CLIDetector.detectAll()`), Defaults (worktree location, notifications, open-recent toggles), Final (add first project or skip).
- `CovenSettingsView` (`Features/Settings/SettingsView.swift`): standard macOS Settings window with 4 tabs — General (worktree location, startup defaults), Agents (detected CLIs with refresh), Notifications (3 toggles), About (version, credits).
- `DiagnosticsView` (`Features/Diagnostics/DiagnosticsView.swift`): hidden behind `Cmd+Option+Shift+L`. Log viewer, "Reveal Log in Finder" button, "Generate Bundle" button that zips sanitized system info + log to Desktop.
- `CovenApp` rewritten: `showOnboarding` state, Settings scene, CovenCommands with diagnostics shortcut.
- `docs/SHIP.md`: code-sign, notarize, and DMG creation docs. Unsigned-build path documented for testers.
- `README.md`: elevator pitch, screenshot, install, "Why Coven", tech stack, requirements, contributing, license.
- Version bumped to 1.0.0 in `project.yml` and Settings About tab.
- Build: zero warnings, zero errors.
