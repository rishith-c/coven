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
