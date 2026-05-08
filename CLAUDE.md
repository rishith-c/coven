# Coven — house rules for any AI agent working on this codebase

## Sources of truth (read these before any work)
1. `docs/PRD.md` — what we're building and why. If a request conflicts, the PRD wins. If the PRD is wrong, update it first, then code.
2. `docs/DESIGN.md` — visual language, motion, components. Created in Prompt 2.
3. `docs/PROGRESS.md` — running log of what's done. Append to this; never rewrite history.
4. `docs/DECISIONS.md` — architecture decision records. Add an ADR when you make a non-trivial choice (library, file layout, naming).

## Stack constraints (non-negotiable)
- Swift 6, SwiftUI on macOS 26.0 Tahoe minimum.
- Liquid Glass via `.glassEffect()` and `GlassEffectContainer`. NOT custom blur views, NOT `.ultraThinMaterial` on elevated surfaces.
- SwiftData for project / session metadata. Project documents live as files in the repo so agents can read them.
- SwiftTerm for PTY hosting (specifically `LocalProcessTerminalView` via `NSViewRepresentable`). Not custom subprocess UI.
- `Foundation.Process` for shelling out to `git`. No third-party Git library.
- No Electron, no web views, no React. This is a native app.
- No Anthropic API SDK at runtime. PRD chat spawns the user's `claude` CLI as a subprocess.
- No subscription credentials are ever stored in app code. Any future credential goes through macOS Keychain — never UserDefaults, never plaintext.

## Code style
- SwiftUI views < 150 lines. Extract subviews ruthlessly.
- One type per file unless trivially related (< 30 lines together).
- `// MARK:` separators for logical sections.
- No force unwraps outside of preview / test code.
- Prefer `@Observable` over `ObservableObject`. We target macOS 26.
- Use `Task { ... }` and structured concurrency. No completion handlers.
- Strict concurrency checking is on; treat warnings as bugs.

## What to do before claiming a task is done
1. `swift build` succeeds (or Xcode build for the app target) with no warnings.
2. App launches and the new feature is visually verifiable on screen.
3. Append a one-line summary to `docs/PROGRESS.md` under today's date.
4. If you made a non-trivial architectural choice, append an ADR to `docs/DECISIONS.md`.
5. If you touched a public type, regenerate any affected previews.

## Subagent policy (you are running in Claude Code)
- Use subagents for: parallel codebase exploration, large-file reads, anything you'll discard after summarizing.
- Don't use subagents for: single-file edits, small refactors, anything where you need the context downstream.
- When unsure, do the work directly.

## Skills to invoke explicitly
- `impeccable` after any UI work — its vocabulary (timing values, motion philosophy, anti-patterns) catches generic AI aesthetic even though it's web-trained.
- `emil-design-eng` for any animation / transition decision — translate timing values (200–350 ms standard, 150–250 ms micro) directly to SwiftUI.

## What this app is NOT
- Not a code editor.
- Not a git client.
- Not a chat app.
- Not cross-platform.

If you find yourself adding features in those directions, stop and re-read the PRD's "Non-goals" section.
