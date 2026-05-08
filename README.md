# Coven

A native macOS app that lets you run multiple AI coding agents — Claude Code, Codex, Gemini, and Cursor — against the same project, with a shared context layer that every agent reads from. Sessions are tabbed per project, each running in its own git worktree so agents can't stomp on each other's edits.

![Coven workspace](docs/screenshots/06_tabs.png)

## Install

### End users

Download the latest DMG from the [Releases](../../releases) page. Open and drag Coven to Applications.

### Contributors

```bash
git clone https://github.com/rishith-c/coven.git
cd coven
brew install xcodegen  # if not installed
xcodegen generate
open Coven.xcodeproj
# Build and run (Cmd+R) — requires macOS 26 Tahoe + Xcode 26
```

## Why Coven?

Other tools solve pieces of this problem. Coven brings three things together:

- **Shared context layer.** One canonical `docs/PRD.md` and `docs/DESIGN.md` per project. Coven generates agent-specific rules files (`CLAUDE.md`, `AGENTS.md`, `GEMINI.md`, `.cursor/rules`) as thin pointers — conventions never drift between agents.
- **Doc chat.** Edit your PRD and design system through a chat panel that spawns your own Claude Code CLI. No API key needed; your existing Claude Max subscription powers it.
- **Cross-agent inbox.** Agents can mention each other. Messages flow through JSONL inbox files. The user is always in the loop — nothing auto-sends.

What Coven doesn't do: cloud sync, mobile companion, code editing, conflict resolution, billing. It's a local orchestration shell over CLIs you already have installed.

## Tech stack

- Swift 6 with strict concurrency
- SwiftUI on macOS 26 Tahoe (Liquid Glass)
- SwiftData for project/session metadata
- SwiftTerm for PTY hosting
- Git worktrees for session isolation
- File-system JSONL for cross-agent messaging

## Requirements

- macOS 26.0 Tahoe or later
- At least one AI coding CLI installed:
  - [Claude Code](https://docs.anthropic.com/en/docs/claude-code) (`claude`)
  - [Codex](https://github.com/openai/codex) (`codex`)
  - [Gemini CLI](https://github.com/google-gemini/gemini-cli) (`gemini`)
  - Cursor agent (`cursor-agent`)

## Contributing

1. Fork the repo
2. Create a feature branch
3. `xcodegen generate && xcodebuild -scheme Coven build` — zero warnings required
4. Open a PR with a clear description of what changed and why

Read `CLAUDE.md` for code style and architectural rules. Read `docs/PRD.md` for the full product spec.

## License

MIT
