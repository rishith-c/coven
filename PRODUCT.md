# Product

## Register

brand

## Users

Senior developers and engineering leads who run multiple AI coding agents simultaneously. They work in dimly lit home offices or late-night sessions, managing 3-5 agent sessions across different projects. They think in terminals, not GUIs. They value density over comfort, speed over hand-holding. They already know what they're doing; the tool should match their pace.

## Product Purpose

Coven is a native desktop command center for orchestrating AI coding agents (Claude Code, Codex, Gemini CLI, Cursor Agent) from a single workspace. It replaces the chaos of multiple terminal windows with a unified interface that treats each agent session as a first-class citizen. Success looks like: a developer running four agents across two projects, switching between them as fluidly as browser tabs, with cross-agent messaging and shared context.

## Brand Personality

Sharp. Dense. Technical. The personality of a precision instrument, not a consumer app. Coven speaks in the language of its users: terse, competent, zero filler. It earns trust through information density and responsiveness, not through friendliness or decoration. The emotional register is controlled confidence: the feeling of a well-configured workstation.

## Anti-references

- Electron bloat (Slack, Teams, Discord): heavy frames, rounded everything, emoji reactions, casual tone, wasted whitespace. Coven is the opposite of chatty.
- VS Code / IDE clones: Coven orchestrates agents, it is not a code editor. No file trees, no syntax highlighting panels, no minimap. Different tool, different shape.
- Generic SaaS dashboards: card grids, gradient accents, onboarding carousels. Nothing that looks like it was assembled from a Tailwind UI template.
- Neon dev-tool startups: animated gradients, "disrupting" energy, gamer aesthetics.

## Design Principles

1. **Density is respect.** Every pixel should carry information. Whitespace is deliberate rhythm, never padding to fill a viewport. Users are experts; don't insult them with oversized touch targets or training wheels.
2. **The interface disappears.** The best state is when the user forgets they're using Coven and just sees their agents working. Chrome should be minimal, transitions instant, surfaces quiet.
3. **Monochrome is the constraint.** Black and white with near-zero chroma. Color enters only as semantic signal (status, errors, live indicators). The restraint is the identity.
4. **Speed is a feature.** Every interaction should feel instantaneous. No loading spinners where a skeleton could go, no transitions longer than 150ms, no animations that delay input.
5. **Terminal-native, not terminal-cosplay.** Respect the mental model of terminal users without literally recreating a terminal. Keyboard shortcuts, command density, information hierarchy; not green-on-black nostalgia.

## Accessibility & Inclusion

Best effort. Focus contrast ratios on readability within the monochrome palette. Keyboard navigation is essential (these users expect it). Reduced motion: respect prefers-reduced-motion for any animation added.
