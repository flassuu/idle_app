# Dashboard

The home screen: one place where every module shows its slice of today.

## Sections

| Section | Source | Default |
|---|---|---|
| greeting | date and time of day | always |
| today's tasks | tasks due today | always |
| habits | habits with `showOnDashboard` | always |
| active projects | projects with `isActive` | always |
| bad habits | active bad habits and their timers | always |
| quick stats | aggregated counters | when data exists |

The order and visibility are user settings. A hidden section is not built at
all; it is not just invisible.

## Interaction

- The page is a horizontal `PageView` driven by the toolbar; each tab keeps its
  own scroll position.
- Tiles are swipeable horizontally. While a tile is dragging, vertical scrolling
  is blocked — otherwise the gesture arena gives the drag to the list.
- A tile uses raw pointer events (`Listener`), not `GestureDetector`, for the
  same reason. Do not "simplify" this to a gesture detector.
- Completing or deleting from a tile shows an overlay snackbar positioned above
  the toolbar, not a `ScaffoldMessenger` snackbar.

## Rules

- The dashboard reads; it does not own data. Every mutation goes through the
  feature repository that owns the row.
- Each section has its own provider. Do not fetch everything in one query just
  to render one section.
- Empty sections render an empty state, not a zero.
- The greeting is the only time-dependent text and it must not rebuild the whole
  page every minute.

## Files

- `lib/features/home/ui/home_screen.dart` — page, tiles, gestures
- `lib/features/home/providers/` — section state and layout settings

## Invariants

- No business logic here. If a rule is needed, it belongs to the feature that
  owns the data.
- The toolbar and FAB are part of the shell, not of this screen.
