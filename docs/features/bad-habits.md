# Bad habits

> **Status: not implemented.** `BadHabit` and `BadHabitLog` exist in the schema
> and `/addictions` renders a placeholder screen. This is the contract to build
> against.

## Model

- `BadHabit` — the habit being avoided.
- `BadHabitLog` — one relapse, with `occurredAt` and optional notes (the trigger).

## Behaviour

The module reports time since the last relapse, not a positive streak.

- The counter updates once per second while the screen is visible and stops when
  it is not. It is a display concern; nothing is stored.
- Logging a relapse writes a row immediately. There is no undo — deleting the
  last log is the correction.
- Statistics are computed from logs, never stored:
  - count this month, this year, total;
  - longest gap between relapses, including the gap to now;
  - shortest gap between relapses.
- A habit with no logs shows "never", not zero days.

## Screens

| Route | Screen | State |
|---|---|---|
| `/addictions` | list with live counters | placeholder |
| habit detail | stats, calendar, recent logs | not built |

## Files

- `lib/features/bad_habits/models/`
- `lib/features/bad_habits/ui/addictions_screen.dart`

## Open questions

- Time formatting is currently localised only in Russian strings; English copy
  needs its own wording ("12 h 34 m ago").
- Should a relapse be editable (time, note), or append-and-delete only? Not
  decided.
