# Pomodoro and projects

> **Status: not implemented.** `Project`, `ProjectSubTask` and `PomodoroSession`
> exist in the schema, and `/projects` and `/pomodoro` render a placeholder
> screen. Nothing below is running yet — it is the contract to build against.

## Model

- `Project` — a container for tracked time, with a running total in minutes.
- `ProjectSubTask` — a backlog item with three states: backlog, in progress,
  done.
- `PomodoroSession` — one timed block: planned minutes, actual minutes, whether
  it completed, optional notes, optional link to a subtask.

## Timer

States: idle → running → paused → completed or interrupted.

- The timer counts down from a planned duration; the duration is per session and
  can be custom, not only 25 minutes.
- Pause freezes the remaining time; resume continues it.
- Completing writes a session with `completed = true` and the actual duration.
- Skipping discards the session without writing a row and without adding time to
  the project.
- The timer must survive a screen change; it belongs to a service, not to a
  widget.

## Session recording

On completion the app inserts a session and adds `actualDurationMinutes` to
`Project.totalPomodoroMinutes` in the same transaction. A session is never
edited after it is written.

## Calendar and stats

Per project: a heatmap of working days for the last six months. Cell intensity is
session count or minutes; tapping a day lists its sessions.

## Screens

| Route | Screen | State |
|---|---|---|
| `/projects` | project list, total time, start button | placeholder |
| `/pomodoro` | full-screen timer | placeholder |
| project detail | heatmap, subtasks, recent sessions | not built |

## Files

- `lib/features/pomodoro/models/`
- `lib/features/pomodoro/ui/projects_screen.dart`, `pomodoro_screen.dart`

## Open questions

- Does the timer use a background isolate or a foreground service? Not decided.
- Does a session keep running when the app is killed? Not decided.
- Should a completed session mark its subtask as done automatically, or only
  offer it? Not decided.
