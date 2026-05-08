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
