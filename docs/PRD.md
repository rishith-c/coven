# Coven — Product Requirements Document

## 1. What it is
Coven is a native macOS application that lets a developer run multiple AI coding agents — Claude Code, Codex, Gemini, and Cursor's CLI agent — against the same project, with a shared context layer (PRD, design system, conventions) that every agent reads from. Sessions are tabbed per project, and each session lives inside its own git worktree so agents cannot stomp on each other's edits. Coven is a UI shell over the user's already-installed CLI binaries — it never proxies subscription auth.

## 2. Who it's for
A developer who already pays for Claude Max and ChatGPT (and possibly Cursor or Gemini), uses each agent for what it's best at, and is tired of writing the same project conventions into `CLAUDE.md`, `AGENTS.md`, `GEMINI.md`, and `.cursor/rules` separately. They run macOS, ship native or web software, and want a single canvas to orchestrate parallel agent sessions without merge conflicts or context drift.

## 3. The three problems it solves
1. **Shared context.** A single canonical `docs/PRD.md` and `docs/DESIGN.md` per project. Coven generates the per-agent rules-files (`CLAUDE.md` / `AGENTS.md` / `GEMINI.md` / `.cursor/rules`) as thin pointers to those canonical sources, so conventions never drift between agents.
2. **Workspace isolation.** Every agent session runs inside its own git worktree under `.coven/worktrees/<session-id>/`, so two agents can edit the same logical file without colliding. Merging back to main is an explicit user action.
3. **Subscription-aware spawning.** Coven spawns the user's installed CLI binaries (`claude`, `codex`, `gemini`, `cursor-agent`) as subprocesses. They authenticate through their own `~/.claude/.credentials.json`, `~/.codex/auth.json`, and so on. Coven never sees, stores, or transmits the user's subscription tokens.

## 4. Non-goals (v1)
- **Not a code editor.** Use VS Code / Xcode / Cursor for actual file editing; Coven shows agent terminals, not source.
- **Not a Git client.** Just enough git to manage worktrees (create, list, prune, fast-forward merge). No staging UI, no commit graph, no rebase tools.
- **Not a chat app.** The built-in chat is exclusively for editing `docs/PRD.md` and `docs/DESIGN.md`. No general Q&A or open-ended conversation.
- **Not cross-platform.** macOS 26 Tahoe and later. No Windows, Linux, iPad, or web companion.
- **Not a billing layer.** Coven never sees money. The user's existing subscriptions power everything.

## 5. The core mental model
- A **project** is a folder + a git repo + a `.coven/` directory holding the PRD, design system, agent inboxes, and per-session metadata.
- Each **agent session** runs in its own git worktree under `~/Library/Application Support/Coven/Worktrees/<projectId>/<sessionId>/` — *outside* the repo so `git status` in the user's main checkout stays clean.
- Every agent session, on launch, has a generated rules-file (`CLAUDE.md` etc.) at its worktree root that points to `docs/PRD.md` and `docs/DESIGN.md` — the canonical, single-source documents.
- Cross-agent messages flow through `.coven/inboxes/<agent>.jsonl` files: append-only, line-delimited JSON. An agent writes to peer inboxes; the peer's UI surfaces unread messages.

## 6. v1 feature list

**F1. Project sidebar.** Left rail listing all known projects. Each project has a name, a folder path, and a last-opened timestamp. New projects added via "+" button (folder picker).

**F2. Per-project view.** When a project is selected, the main pane shows tabbed agent sessions across the top, a chat / list / code segmented control just below, and the active surface fills the rest.

**F3. Spawn agent session.** A "+ New session" affordance lets the user pick an agent (Claude Code, Codex, Gemini, Cursor agent). Coven (a) creates a worktree at `.coven/worktrees/<session-id>/`, (b) writes the appropriate rules-file pointing to `docs/PRD.md` and `docs/DESIGN.md`, (c) auto-installs the impeccable + emil-design-eng skills into `<worktree>/.claude/skills/` for Claude sessions, (d) spawns the CLI binary inside a SwiftTerm PTY.

**F4. PRD chat surface.** A chat panel that edits `docs/PRD.md` by spawning `claude --output-format stream-json -p "..."` as a subprocess. Streams tokens into the UI. The user's Claude Max subscription powers this — no API key required to use Coven.

**F5. Design system chat surface.** Same mechanism as F4, but edits `docs/DESIGN.md`.

**F6. Cross-agent inbox.** A Claude tab can `@codex` (or `@gemini`, etc.) — Coven appends a JSONL line to `.coven/inboxes/codex.jsonl`. The Codex tab shows an unread badge; clicking surfaces the message and lets the user send it into the Codex CLI's stdin.

**F7. Worktree merge-back.** A "Merge to main" action per session: fast-forward only. On conflict, surface a clear "this session has diverged" state and link the user to their external git tool. Coven does not resolve conflicts.

**F8. Onboarding.** First launch: detect which CLIs are installed (`which claude`, `which codex`, `which gemini`, `which cursor-agent`). For each missing CLI, show a card with the official install command. No silent installs.

**F9. Rules-file generation.** When a project is created, Coven writes `CLAUDE.md` / `AGENTS.md` / `GEMINI.md` / `.cursor/rules/coven.md` at the project root. They all reduce to "read `docs/PRD.md` and `docs/DESIGN.md` before any work." User edits are preserved; Coven never overwrites without confirmation.

**F10. Skills auto-install.** When a Claude Code session is spawned, Coven copies the impeccable and emil-design-eng skills from a bundled location into `<worktree>/.claude/skills/`. Idempotent.

**F11. Persistence.** SwiftData stores: project list, session list, last-opened timestamps, window sizes. Project documents (`docs/PRD.md`, `docs/DESIGN.md`, `.coven/inboxes/*`, generated rules files) live as files in the repo so agents can read them — never inside SwiftData.

**F12. Liquid Glass surfaces.** Sidebar, tab bar, segmented control, chat composer, and onboarding cards use `.glassEffect()` and `GlassEffectContainer`. Translucent-black aesthetic per the visual direction.

**F13. Sapphire accent.** Active tab indicator, primary buttons, focus rings, and unread badges use a single sapphire token defined in `DESIGN.md`.

**F14. Keychain hygiene.** Coven never stores subscription credentials. Any future credential (e.g. a webhook token for v2 features) must use macOS Keychain — never UserDefaults, never a plaintext file. Architectural rule, enforced in code review and in `docs/DECISIONS.md`.

**F15. Decisions log.** `docs/DECISIONS.md` is updated by the human and by AI agents whenever a non-trivial choice is made. Format: `## YYYY-MM-DD — Title`, two paragraphs (context, decision).

## 7. Tech stack
- **Language:** Swift 6, with strict concurrency checking on.
- **UI:** SwiftUI on macOS 26 Tahoe minimum (required for Liquid Glass APIs).
- **Terminal hosting:** SwiftTerm via `NSViewRepresentable` (specifically `LocalProcessTerminalView`).
- **Persistence:** SwiftData for app/project/session metadata; raw filesystem for project documents.
- **Process model:** `Foundation.Process` driven by SwiftTerm's PTY.
- **Git:** Shell out to `git` CLI for worktree, status, fast-forward merge. No third-party Git library.
- **Inter-agent IPC:** JSONL files at `<project>/.coven/inboxes/<agent>.jsonl`.
- **Skills bundling:** impeccable + emil-design-eng installed into `<worktree>/.claude/skills/` per Claude session.
- **Forbidden:** Electron, web views, React, custom blur layers, third-party Git libs, Anthropic API SDK at runtime.

## 8. File / folder conventions

**Project root layout (any project Coven manages):**
```
<project-root>/
├── .git/
├── .coven/                     # gitignored
│   ├── settings.json           # per-project Coven settings
│   ├── inboxes/                # cross-agent message bus
│   │   ├── claude.jsonl
│   │   ├── codex.jsonl
│   │   ├── gemini.jsonl
│   │   └── cursor.jsonl
│   └── sessions/               # per-session metadata + transcript.jsonl
├── docs/
│   ├── PRD.md
│   ├── DESIGN.md
│   ├── PROGRESS.md
│   └── DECISIONS.md
├── CLAUDE.md                   # generated, points to docs/PRD.md + docs/DESIGN.md
├── AGENTS.md                   # generated, same
├── GEMINI.md                   # generated, same
├── .cursor/rules/coven.md      # generated, same
└── ...rest of user's project...
```

**Per-worktree extras (Claude sessions only):**
```
<worktree>/.claude/skills/impeccable/
<worktree>/.claude/skills/emil-design-eng/
```

**Coven app data (under `~/Library/Application Support/Coven/`):**
- `Coven.store` — SwiftData store for project list and session metadata.
- `Worktrees/<projectId>/<sessionId>/` — git worktrees. Live *outside* the repo so the user's `git status` is unaffected by Coven's parallel sessions.
- Bundled skills source-of-truth (copied from app bundle into project worktrees on first use).

## 9. Visual language
Arc-inspired translucent black with aerogel highlights, generous whitespace, and type-driven hierarchy. Liquid Glass material on every elevated surface — sidebar, tab bar, segmented control, chat composer, onboarding cards — using SwiftUI's native `.glassEffect()` and `GlassEffectContainer` rather than custom `.ultraThinMaterial` views. The accent is a single **sapphire** token, applied sparingly: active tab indicator, primary button fill, focus ring, unread badge dot. Text is white at high contrast against deep-black glass. Motion is restrained — Emil's vocabulary applies: 200–350 ms for major transitions, 150–250 ms for micro-interactions, ease-out for entrances, ease-in-out for shape morphs. `docs/DESIGN.md` (Prompt 2) elaborates with concrete tokens, components, and motion specs.

## 10. Out of scope for v1, planned for v2
- Cloud sync of project metadata across devices.
- Windows / Linux ports.
- iOS or iPad companion.
- Custom skill authoring inside the app (v1 ships with impeccable + emil bundled; user can edit on disk but no in-app editor).
- Billing, paid tiers, or any monetization.
- Voice or vision input.
- Direct Anthropic API integration (v1 is strictly subprocess-driven).
- Built-in code editor or git client features beyond worktree management.
