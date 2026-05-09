# Design

## Theme

Dark. Physical scene: a developer at 1am, single ultrawide monitor in a dim room, four agent sessions running, switching between them with keyboard shortcuts. The ambient light is the screen itself. Dark is not a style choice; it is the only answer for sustained low-light use at this density level.

## Color Strategy

Restrained. Tinted neutrals toward warm gray (slight ochre undertone, not blue-cold). One accent: pure white for interactive emphasis. Color enters only as semantic signal.

### Palette

| Role | Value | Usage |
|---|---|---|
| Surface | oklch(0.14 0.005 70) | Primary background. Near-black with the faintest warm tint. |
| Surface elevated | oklch(0.18 0.005 70) | Panels, popovers, dropdowns. One step above surface. |
| Surface inset | oklch(0.10 0.005 70) | Recessed areas: tab bar background, sidebar background. Darker than surface. |
| Surface hover | oklch(0.22 0.005 70) | Interactive hover state. Subtle lift. |
| Text primary | oklch(0.95 0.005 70) | Body text, headings. Not pure white; warm-tinted. |
| Text secondary | oklch(0.68 0.005 70) | Labels, descriptions, inactive items. |
| Text tertiary | oklch(0.45 0.005 70) | Hints, timestamps, disabled text. |
| Separator | oklch(0.95 0 0 / 0.08) | Default dividers. Nearly invisible. |
| Separator strong | oklch(0.95 0 0 / 0.14) | Emphasized dividers, borders on active elements. |
| Accent | oklch(0.95 0.005 70) | Primary interactive: buttons, active states, focus rings. |
| Accent dim | oklch(0.95 0 0 / 0.12) | Accent backgrounds, subtle highlights. |
| Live | oklch(0.72 0.19 145) | Agent running indicator. Green. Only semantic color that persists. |
| Error | oklch(0.63 0.22 25) | Error states, destructive actions. Red. |
| Warning | oklch(0.78 0.16 85) | Warnings. Amber. |

### Rules

- No pure black (#000) or pure white (#fff). All neutrals carry oklch chroma 0.005 at hue 70 (warm).
- Semantic colors (live, error, warning) appear only as small indicators: dots, badges, border accents. Never as backgrounds larger than 24px.
- Interactive elements use text-primary on hover, text-secondary at rest, text-tertiary when disabled.

## Typography

### Font Stack

- Sans: Geist (variable, 100-900)
- Mono: Geist Mono (variable, 100-900)

### Scale

| Step | Size | Weight | Line height | Usage |
|---|---|---|---|---|
| Display | 22px | 600 | 28px | Page titles (Home hero, onboarding headings) |
| Title | 15px | 600 | 20px | Section headers, modal titles |
| Body | 13px | 400 | 20px | Default text, descriptions |
| Caption | 12px | 500 | 16px | Tab labels, sidebar items, button text |
| Micro | 11px | 500 | 16px | Timestamps, badges, secondary metadata |
| Nano | 10px | 500 | 14px | Section labels (uppercase + tracking-wider) |

### Rules

- Section labels: nano size, font-weight 500, uppercase, letter-spacing 0.05em, text-tertiary.
- Body line length: never exceeds 65ch.
- Mono font for: file paths, CLI commands, version strings, code snippets.

## Spacing

Base unit: 4px. Spacing follows a non-linear rhythm, never uniform.

| Token | Value | Usage |
|---|---|---|
| space-1 | 4px | Tight gaps: icon-to-label, inline elements |
| space-2 | 8px | Default component internal padding |
| space-3 | 12px | Sidebar item padding, tab padding |
| space-4 | 16px | Section padding, panel margins |
| space-6 | 24px | Between sections |
| space-8 | 32px | Major section breaks |
| space-12 | 48px | Page-level breathing (onboarding, home) |

## Radius

| Token | Value | Usage |
|---|---|---|
| radius-sm | 6px | Buttons, tabs, sidebar items, inputs |
| radius-md | 10px | Cards, panels, dropdowns |
| radius-lg | 16px | Modals, large containers |
| radius-xl | 20px | Onboarding containers (rare) |

## Elevation

No box-shadows for surface hierarchy. Hierarchy through background lightness steps only (inset → surface → elevated). Shadow reserved for floating layers (dropdowns, context menus, modals): `0 8px 32px oklch(0 0 0 / 0.5)`.

## Motion

- Duration: 100ms for micro-interactions (hover, focus), 150ms for state transitions (tab switch, panel open), 200ms for larger reveals (modal, drawer).
- Easing: cubic-bezier(0.16, 1, 0.3, 1) for all exits (expo-out). Linear for opacity.
- Never animate layout properties (width, height, top, left). Use transform and opacity only.
- Respect prefers-reduced-motion: disable transform/scale animations, keep opacity transitions.
- Brand entrance moments (onboarding): up to 600ms permitted for choreographed reveals. These are first-impression moments, not task-blocking transitions.

## Components

### Tab Bar
- Height: 36px. Background: surface-inset.
- Tabs: caption size, 32px tall, rounded-t radius-sm. Active tab: surface background, text-primary, top+side borders. Inactive: text-secondary, no border.
- Close button: 10px X icon, opacity 0 → 1 on group hover.
- Drag region fills remaining space for Tauri window dragging.

### Sidebar
- Width: 240px fixed. Background: surface-inset.
- Logo: circumpunct (circle with dot), 20px. Brand mark, not a wordmark.
- Section labels: nano uppercase. Sections: Pinned, Recents.
- Project rows: caption size, 2px status dot, truncated name. Hover: surface-hover + text-primary.
- Context menu: surface-elevated, radius-sm, shadow-xl.

### Session Bar
- Height: 36px. Sits below tab bar within project view.
- Session chips: caption size, 6px status dot (colored by status), agent icon, truncated name.
- New session: Plus icon button with dropdown for agent selection.

### Terminal
- Full-bleed within workspace. No wrapper padding beyond 8px.
- Theme matches surface palette exactly. Cursor: bar, blinking.
- Font: Geist Mono 13px, line-height 1.5.

### Settings
- Inline panel (slide-over or modal). Not a separate page.
- Agent CLI cards: surface background, full border, icon + name + path/version + status indicator.

### Onboarding
- Full-screen takeover. Centered content, max-width 440px.
- Three steps: welcome → detecting → ready.
- Primary CTA: white button with black text (inverted accent).
