# Architecture Decision Records

## 2026-05-07 — Use xcodegen for project generation

The `.xcodeproj` package is a 1000-line `pbxproj` file that diffs poorly, merges worse, and hides intent. We need the project layout to be reviewable by humans and editable by AI agents in subsequent prompts.

xcodegen reads `project.yml` (declarative, ~50 lines) and regenerates the `.xcodeproj` deterministically. The yml is checked in; the `.xcodeproj` is checked in too (so first-time clones work without xcodegen installed) but is regenerated whenever `project.yml` changes. xcodegen is widely used in production iOS/macOS projects (Tuist is the alternative; it's heavier and Swift-DSL based — overkill for a single-target app).

## 2026-05-07 — Force dark mode at the app level

`docs/DESIGN.md` ships dark-mode color values only; light-mode is explicitly out of scope for v1. Rather than ship half-broken light values, we force dark via `.preferredColorScheme(.dark)` on the root view. When v2 introduces a light variant, we drop the modifier and fill in the alternate hex values in each colorset.

## 2026-05-07 — Liquid Glass via `.glassEffect()`, never `.ultraThinMaterial`

macOS 26 Tahoe ships native Liquid Glass APIs (`.glassEffect()`, `GlassEffectContainer`). `.ultraThinMaterial` is the previous-generation visual-effect-view wrapper and produces a flatter, less responsive look. We target Tahoe specifically; using the older API would defeat the deployment-target choice. Materials.swift exposes three modifiers (`.covenSidebar()`, `.covenGlass()`, `.covenPanel()`) so view code never names the underlying API directly — if Apple revises it, we change one file.

## 2026-05-07 — App icon: circumpunct (provisional)

Two candidates were considered:
1. **Hexagram** (six-pointed star) — leans into the "coven of six" reading and the name's mystical undertone. Strong silhouette but legible occult reference may be off-putting at app-icon scale; harder to render crisply at 16 pt menu-bar size.
2. **Circumpunct** (circle with a centered dot) — reads as "many agents converging on one point," which matches the product thesis exactly. Minimal, scales cleanly, no occult baggage.

Picked **circumpunct** for v1. Implemented inline as `CovenAppMark` in `SidebarView.swift` (single SwiftUI view, no asset). When we ship a real `.icns`, we'll do a proper iconography pass with shadow, gloss, and the sapphire token; the silhouette stays.

## 2026-05-07 — Aerogel chassis, not opaque deep-canvas

The first build painted the workspace with a solid `canvas/2` background. Result felt like a generic dark IDE — the user's reaction was "like Arc browser, neumorphic translucent silver aerogel, you should see the desktop behind it." Correct. Pivoting:

- The `NSWindow` is now non-opaque (`isOpaque = false`, `backgroundColor = .clear`, `titlebarAppearsTransparent = true`) via a `WindowAccessor` `NSViewRepresentable`.
- A `WindowChassis` view fills the window through `.containerBackground(for: .window)`. It stacks `.ultraThinMaterial` + a thin `Color.black @ 18%` for text-contrast + a top-leading `white @ 6%` light-scatter gradient. This is the "silver aerogel substrate."
- The sidebar uses `.thinMaterial` (slightly thicker than the chassis) plus a 10% black tint so it reads as a band on top of the chassis.
- Empty/landing surfaces (welcome view, future drop zones) carry NO background — the chassis shows through.
- Solid `canvas/2 @ 92%` panels are reserved exclusively for **text-dense** content (transcripts, code, file lists) where readability would collapse over glass.

The DESIGN.md layering section was rewritten to encode this. `.ultraThinMaterial` is now permitted **only** at the window-chassis layer; floating chrome must still use `.glassEffect()` so it morphs.

## 2026-05-07 — Worktrees live outside the repo

The first PRD draft had agent worktrees at `<project-root>/.coven/worktrees/<sessionId>/`. The user's main checkout would then list those worktrees in `git status` (or worse, treat them as nested-repo noise) and accidentally diff Coven's parallel work into the human's commits. Pivoted: worktrees live at `~/Library/Application Support/Coven/Worktrees/<projectId>/<sessionId>/`. The user's repo stays Coven-clean. This is the same pattern Conductor.app uses, and matches macOS conventions for app-managed-but-user-facing data.

`docs/PRD.md` sections 5 and 8 updated to match. The `.coven/` directory inside the repo now only holds `settings.json`, `inboxes/`, and `sessions/` (per-session metadata + transcripts) — not worktrees.

## 2026-05-07 — `AgentKind` is `claude/codex/gemini/cursor`, not `opencode`

The user's Prompt 1 interview answer selected Claude Code + Codex + Gemini + Cursor agent and explicitly *excluded* OpenCode. The Prompt 3 instructions showed `case claude, codex, gemini, opencode` as an example — that example contradicts the PRD. The PRD wins. v1 ships with the four interview-selected agents; OpenCode is a v2 candidate.

## 2026-05-07 — `ProjectStore` is `@Observable @MainActor`, injected as plain `@State` on the App

SwiftData's `\.modelContext` is automatically injected by `.modelContainer(_:)` and reaches both views and `.commands { … }`. Application-level state objects, however, do not — `.environment(_:)` on `RootView` is invisible to a Scene-level `.commands` block, so a `NewProjectCommand` struct that read `@Environment(ProjectStore.self)` crashed at launch with "No Observable object of type ProjectStore found." The fix: hold `projectStore` as `@State` on the `App` itself, and inline the `Cmd+N` `Button` directly inside `.commands { CommandGroup(replacing: .newItem) { … } }` so it captures the store by value instead of asking the environment for it.

## 2026-05-07 — SwiftData enum fields use raw-string backing

`@Model final class AgentSession` cannot directly persist a Swift `enum` property; SwiftData's macro-generated storage requires primitive types. Pattern used: persist a `private var agentKindRaw: String` and expose a computed `var agentKind: AgentKind { get/set }` that round-trips through the raw value. Same for `SessionStatus`. The `enum` itself remains the public surface; `.rawValue` is the storage detail.

## 2026-05-07 — `.gitignore` append is idempotent and preserves leading newlines

`ProjectStore.appendGitignoreLine(_:at:)` reads the existing file, splits on `\n`, checks for the trimmed line, and only writes if absent. Adds a leading `\n` only when the existing file is non-empty and didn't end in one. This avoids the typical bug where a fresh-from-clone `.gitignore` ending in a non-newline last line gets concatenated mid-line.

## 2026-05-07 — Color token naming: bare names, except where they shadow SwiftUI

Tokens are exposed as `Color.canvas0`, `Color.ink0`, etc. — namespaced by being on `Color`, no `coven` prefix needed. Exception: `Color.accent` was renamed to `Color.covenAccent` (and `Color.accentDim` → `Color.covenAccentDim`) because `Color.accentColor` is a system property and the visual proximity of `Color.accent` vs `Color.accentColor` is a footgun. Status tokens kept their bare names (`statusLive`, etc.) since SwiftUI has no equivalents to shadow.
