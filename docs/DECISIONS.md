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

## 2026-05-07 — Color token naming: bare names, except where they shadow SwiftUI

Tokens are exposed as `Color.canvas0`, `Color.ink0`, etc. — namespaced by being on `Color`, no `coven` prefix needed. Exception: `Color.accent` was renamed to `Color.covenAccent` (and `Color.accentDim` → `Color.covenAccentDim`) because `Color.accentColor` is a system property and the visual proximity of `Color.accent` vs `Color.accentColor` is a footgun. Status tokens kept their bare names (`statusLive`, etc.) since SwiftUI has no equivalents to shadow.
