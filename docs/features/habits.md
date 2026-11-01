# Habits

Binary habit tracking with frequency rules, streaks, a heatmap, and a two-way
link to Todo.

## Data

`Habit` and `HabitLog`. A log is one completed day for one habit; the row keeps
both the normalised day (`date`) and the exact moment (`completedAt`).

## Frequency

| Type | Rule | Daily task |
|---|---|---|
| daily | every day | created every day |
| weekly | N times per week, any days | created per day until the weekly target is met |
| custom | fixed weekdays in `frequencyDays` | created only on those weekdays |

`frequencyDays` is JSON: weekday numbers, 1 = Monday.

## Habit → Todo

At the start of a new day the app walks the active habits and creates a task for
each one that is due today, with `isFromHabit = true` and `habitId` set. The
link works both ways:

- completing the task writes a `HabitLog`;
- writing a `HabitLog` marks the generated task complete.

Both directions must stay idempotent. A second call on the same day must not
create a second log or a second task.

## Streak

- **daily / custom** — consecutive days with a log, counting back from today.
  The first missed day stops the count. Today without a log is not a break yet.
- **weekly** — consecutive weeks that reached the weekly target.
- **longest streak** — the best run ever recorded, kept independently of the
  current one.

Date rules that matter:

- Store in UTC, compare in local time.
- Normalise a day with `DateTime(year, month, day)` **after** subtracting a day,
  not before — otherwise DST shifts the boundary and a streak breaks by one.
- `trackStreak = false` hides the streak and excludes the habit from it.

## Heatmap

GitHub-style grid, 7 rows by N weeks (default 26). One cell per day, opacity
encodes whether the habit was completed. Days in the future are empty, not zero.

## Screens

| Route | Screen | Contents |
|---|---|---|
| `/habits` | list | habit cards with mini heatmap, today state, streak |
| `/habits/:id` | detail | stats, full heatmap, this week, mark complete |

## Files

- `lib/features/habits/models/` — `Habit`, `HabitLog`, `HabitWithStats`
- `lib/features/habits/repository/` — queries, streak, heatmap data
- `lib/features/habits/providers/`
- `lib/features/habits/ui/`

## Invariants

- One log per habit per day.
- Streak and heatmap are computed from logs, never stored as a counter.
- Deleting a habit deletes its logs; generated tasks stay but lose the link.
