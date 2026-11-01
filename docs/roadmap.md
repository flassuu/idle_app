# Roadmap

What is done, what is next, and what is only a placeholder.

The state table is the honest one: a row moves to "done" when the screen works
end to end, not when the files exist. Re-check it against `lib/features/` before
planning a phase.

## State at 2026-11-01

| Module | Route | State |
|---|---|---|
| tasks | `/tasks` | done — CRUD, subtasks, categories, recurring, filters |
| habits | `/habits` | done — frequencies, streak, heatmap, todo sync |
| dashboard | `/home` | done — tiles, reorder, swipe, overlay snackbar |
| settings | `/settings` | done — appearance, toolbar, locale, backup |
| backup | `/settings/backup` | done — export, preview, section restore |
| projects | `/projects` | placeholder screen |
| pomodoro | `/pomodoro` | placeholder screen |
| bad habits | `/addictions` | placeholder screen |
| stats | `/stats` | placeholder screen |

## Phases

### Phase 1 — Foundation

Database, theme, router, Todo, Dashboard. **Done.**

### Phase 2 — Habits and Pomodoro

Habits are done. Pomodoro is not: the schema exists, the timer does not. Contract
in [features/pomodoro.md](features/pomodoro.md).

Remaining: timer service, session recording, project list, project detail with
heatmap and subtasks, dashboard section.

### Phase 3 — Bad habits, stats and polish

Bad habits and stats are placeholders. Contract for bad habits in
[features/bad-habits.md](features/bad-habits.md).

Remaining: relapse log and counters, stats screen, notifications, empty states,
edge cases on dates.

Localisation is done for EN and RU and was pulled forward from this phase.

### Phase 4 — Platforms and integrations

Not started. Candidates, in no agreed order: Markdown export and import for
Obsidian, iOS, web, desktop, community translations.

> Open question: the order of Phase 4 is undecided. The free-form list lives in
> the vault `Ideas.md`; decide before starting any of it.

## Rules

- One phase at a time; a phase closes when its milestone runs on a device.
- A placeholder screen is not progress. Count behaviour, not files.
- New scope goes to the bottom of the list with a date, never silently into the
  current phase.
