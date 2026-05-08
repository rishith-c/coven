# Coven — Design Language

## Source of inspiration
Arc browser's translucent black with aerogel highlights — generous whitespace, type-driven hierarchy, restrained motion. We lean into macOS 26 Tahoe's native Liquid Glass APIs rather than custom blur views.

## The mental model: aerogel chassis, desktop reads through
- **Window**: non-opaque (`NSWindow.isOpaque = false`) — the desktop is visible through every layer.
- **Chassis**: a translucent silver-aerogel substrate fills the window. Built as `canvas/0 @ 42%` over `.thinMaterial`, with a soft top-leading light scatter. This is what the user sees in any "empty" region.
- **Sidebar**: slightly thicker aerogel — `canvas/1 @ 32%` over `.thinMaterial` plus a subtle top-edge highlight — feels like a separate vertical band over the chassis. No rounded corners; runs the full height with a hairline trailing edge.
- **Floating chrome**: Liquid Glass via `.glassEffect()` for popovers, command bar, and the active-tab indicator. Used for elements that should *morph* and respond to interaction.
- **Content layer**: solid panels (`canvas/2 @ 92%`) for **text-dense** surfaces only — agent transcripts, code output, file lists. Empty/landing surfaces stay translucent so the desktop bleeds through.
- **Accent**: **sapphire**, used **sparingly** — agent activity dot, primary action, focus ring. Never as a large fill.

## Color tokens
Every named token below is a color set in `Assets.xcassets`. View code reads from `Color.canvas0`, never from a hex literal.

| Token        | Dark mode (hex)  | Role                                                    |
|--------------|-------------------|---------------------------------------------------------|
| canvas/0     | `#08090B`         | Window background. Deepest layer.                       |
| canvas/1     | `#0F1116`         | Sidebar surface (when not glass).                       |
| canvas/2     | `#14171D`         | Content panel surface.                                  |
| canvas/3     | `#1B1F27`         | Elevated card / popover.                                |
| ink/0        | `#F2F3F5`         | Primary text.                                           |
| ink/1        | `#B5B9C2`         | Secondary text.                                         |
| ink/2        | `#7C828F`         | Tertiary / labels.                                      |
| ink/3        | `#3A3F4A`         | Disabled / dividers.                                    |
| accent       | `#3F7BFF`         | Sapphire. Active tab indicator, primary button, focus.  |
| accent/dim   | `#2B4F9E`         | Sapphire at ~60% saturation. Hover/idle accent states.  |
| status/live  | `#5BD7A1`         | Agent currently working (animated pulse).               |
| status/idle  | `#7C828F`         | Agent ready (matches ink/2).                            |
| status/error | `#FF6B6B`         | Agent failed.                                           |
| status/unread| `#FFB45A`         | Unread output dot. Warm amber so it pops on cold canvas.|

Light mode is left as TODO — every color set has a placeholder Light value but is not in scope for v1.

## Typography
SF only. NEVER Inter. NEVER a Google font. NEVER a custom display face.

| Role     | Family             | Size          | Weight    | Use                                    |
|----------|--------------------|---------------|-----------|----------------------------------------|
| Display  | SF Pro Rounded     | `.title2`     | `.medium` | Screen titles only.                    |
| Body     | SF Pro             | `.body`       | `.regular`| Default text.                          |
| Mono     | SF Mono            | `.body`       | `.regular`| All CLI output, file paths, code.      |
| Caption  | SF Pro             | `.caption`    | `.medium` | Metadata, timestamps, badges.          |

## Materials

There are three layers, top to bottom:

1. **Chassis** — applied once at the window level. `canvas/0 @ 42%` over `.thinMaterial` plus a top-leading light-scatter gradient. This is the aerogel substrate. Implemented in `RootView.swift` via `.containerBackground(for: .window) { WindowChassis() }`.
2. **Sidebar/standing chrome** — slightly thicker glass, no rounded corners, runs full height. Implemented as `.covenSidebar()`.
3. **Floating glass** — `.glassEffect()` from macOS 26 for elements that should *morph* (popovers, active tab indicator, command-bar pill). Always wrapped in `GlassEffectContainer(spacing: 8)` when more than one cluster is on screen.

Rules:
- `.ultraThinMaterial` is acceptable **only** at the window-chassis layer (it is the substrate). Floating chrome must use `.glassEffect()` so it morphs.
- Solid `canvas/2 @ 92%` for: agent transcripts, code output, file lists, doc-edit canvas.
- NEVER stack glass on glass without a `GlassEffectContainer` — it muddies the refraction.
- NEVER apply glass to text-dense panels — readability collapses.
- NEVER use a fully opaque background on an "empty" surface (welcome, empty state, dropzones) — the desktop should read through.

The design system exposes three view modifiers:
- `.covenSidebar()` — aerogel band, no clip shape, hairline trailing divider.
- `.covenGlass(radius:)` — rounded floating glass surface for popovers, command bar, tab bar.
- `.covenPanel(radius:)` — solid `canvas/2 @ 92%`, used only for text-dense content.

## Motion
Translated from the emil-design-eng skill's vocabulary into SwiftUI animations. Bake these into named tokens; view code never names a duration inline.

| Use case            | Token name              | Duration | Easing                                              |
|---------------------|-------------------------|----------|-----------------------------------------------------|
| Hover / press       | `.covenHover`           | 150 ms   | `.easeOut(duration: 0.15)`                          |
| Tab switch          | `.covenTabSwitch`       | 220 ms   | `.smooth(duration: 0.22)`                           |
| Sidebar reveal/hide | `.covenSidebar`         | 280 ms   | `.spring(response: 0.28, dampingFraction: 0.85)`    |
| Modal / sheet       | `.covenModal`           | 320 ms   | `.spring(response: 0.32, dampingFraction: 0.8)`     |
| Glass morph         | `.covenGlassMorph`      | 400 ms   | `.smooth(duration: 0.4, extraBounce: 0.05)`         |

Defaults: 220 ms; ease-out for entrances; ease-in-out for shape morphs. NEVER bounce easing on chrome. NEVER `.linear`.

## Spacing scale (multiples of 4)
2, 4, 8, 12, 16, 20, 24, 32, 48, 64. Exposed as `Spacing.s2`, `Spacing.s4`, … View code never has a raw `.padding(13)`.

## Corner radius scale
- `Radius.chip` = 4
- `Radius.button` = 8
- `Radius.input` = 8
- `Radius.card` = 12
- `Radius.panel` = 16
- `Radius.window` = 22 (matches macOS Tahoe's continuous corners)

All corner radii use `RoundedRectangle(cornerRadius: …, style: .continuous)`.

## Anti-patterns (do not do)
- Inter as a font.
- Purple → blue gradient anywhere.
- Cards nested in cards.
- Gray text on a colored background.
- Glass on glass without a `GlassEffectContainer`.
- Glow effects on dark backgrounds (looks AI-generated).
- Bounce easing for chrome.
- Hardcoded hex values in views.
- Emoji as iconography (use SF Symbols).
- `.ultraThinMaterial` on elevated chrome (use `.glassEffect()` — Tahoe has the real thing).
