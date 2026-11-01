# Design system

Visual language for every screen. Based on Material 3 (Material You) with
spring-based motion.

Read this before creating a widget or a screen, and copy the patterns of the
screen you are next to rather than inventing a new one.

## Philosophy

- Dynamic colour on Android 12+, a calm purple fallback everywhere else.
- Large type, rounded shapes, tonal surfaces instead of heavy shadows.
- Motion is physical: springs, slight overshoot, no fixed-duration fades for
  spatial changes.
- One layout idea per screen; the dashboard is the only place that aggregates.

## Colour

The theme is a Material 3 `ColorScheme` generated from a seed, with dynamic
colour on top when the platform provides it.

| Case | Seed |
|---|---|
| Fallback, no dynamic colour | `#7C4DFF` |
| Dynamic colour (Android 12+) | from the wallpaper |

Never use raw hex in a widget. Read roles from `Theme.of(context).colorScheme`:
`primary`, `onPrimary`, `primaryContainer`, `secondary`, `surface`,
`surfaceContainer`, `onSurface`, `onSurfaceVariant`, `error`, `outline`.

Semantic colours that are deliberately outside the scheme:

| Meaning | Colour |
|---|---|
| Priority low | green `#66BB6A` |
| Priority medium | orange `#FFA726` |
| Priority high | red `#EF5350` |

Habit and category colours come from a fixed seven-colour palette (purple, blue,
cyan, green, yellow, deep orange, pink) stored as an int on the row. The same
palette is used by the dashboard tiles and the habit list, so a habit keeps its
colour everywhere.

## Typography

Material 3 type scale, no custom fonts by default. Users may pick a font in
appearance settings.

| Role | Size / weight |
|---|---|
| display | 57–36 / 600–700 |
| headline | 32–24 / 500–600 |
| title | 22–14 / 500 |
| body | 16–12 / 400 |
| label | 14–11 / 500 |

The Pomodoro timer uses a monospace face at a display size, light weight.

## Shape

| Size | Radius | Used for |
|---|---|---|
| small | 8 | buttons, chips, switches |
| medium | 12 | cards, dialogs, snackbars |
| large | 16 | bottom sheets |
| pill | 32 | the toolbar container |

Cards use `surfaceContainer` with `BorderRadius.circular(12)` and a small
vertical margin. Tappable cards get an `InkWell` with the same radius.

## Elevation

Tonal surfaces, not shadows. Level 0 is flat; higher levels tint the surface
with the primary colour. `ThemeData(useMaterial3: true)` does this; do not
hand-roll elevation colours.

## Components

| Component | Widget | Note |
|---|---|---|
| toolbar | custom `Container` | pill shape, `Listener` swipe, animated selection |
| FAB | `FloatingActionButton` | menu opens as a bottom sheet |
| cards | `Card` | medium shape, `surfaceContainer` |
| lists | `ListTile` or custom row | leading icon, trailing actions |
| heatmap | custom grid | opacity encodes activity |
| timer | custom | monospace, circular progress |
| empty state | icon + title + hint | icon at 40–60% opacity |
| text fields | `TextField` | filled Material 3 style |
| buttons | `FilledButton`, `OutlinedButton`, `TextButton` | in that order of emphasis |

## Motion

Fixed durations are the exception, springs are the rule.

| Category | Properties | Spring |
|---|---|---|
| spatial | position, size, rotation, radius | `stiffness 350, damping 22` (overshoot) |
| effects | colour, opacity | `stiffness 350, damping 35` (critical) |

Speed levels: fast `400/24` for small controls, default `350/22`, slow `280/20`
for full-screen transitions.

- When an object moves **and** fades, use two controllers, one per category.
- `AnimatedSize`, `AnimatedOpacity`, `AnimatedContainer` are allowed for simple
  cases (label expand, simple fade) — `Curves.easeOutBack` for spatial,
  `Curves.easeOutCubic` for effects.
- Do not use `Curves.easeOut*` for a primary spatial animation.
- Haptics: light on selection, medium on delete and toggle, heavy on starting a
  Pomodoro.
- Screen transitions are described in [architecture.md](architecture.md).
- Element reveals use `SmoothAppearAnimation` in `lib/shared/widgets/`: a
  configurable delay, slide and scale, around 125 ms, applied to titles, body
  blocks and staggered list items.

## Theming

Light, dark and system, switchable in appearance settings. An AMOLED mode paints
surfaces pure black. The chosen mode and seed are stored through
`SettingsService`, not in the database and not in the backup.

## Rules

- A new widget starts by studying the closest existing screen.
- If a pattern appears in two features, move it to `lib/shared/widgets/`.
- No hard-coded colours, font sizes or durations.
- Text always uses `textTheme`, never a raw `TextStyle` with a size.
