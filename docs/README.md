# IDLE documentation

Technical documentation for the IDLE app. Written for agents and for the owner,
in that order.

The code is the source of truth for implementation. These files explain intent,
contracts and invariants — the things you cannot read off a widget tree.

## Read this when

| You need to… | Read |
|---|---|
| change a screen or a route | [architecture.md](architecture.md) |
| touch a table, a query or a migration | [data-model.md](data-model.md) |
| build or restyle a widget | [design-system.md](design-system.md) |
| change how tasks behave | [features/todo.md](features/todo.md) |
| change how habits behave | [features/habits.md](features/habits.md) |
| change the dashboard | [features/dashboard.md](features/dashboard.md) |
| work on backup or restore | [features/backup.md](features/backup.md) |
| start Pomodoro, addictions, projects or stats | [features/pomodoro.md](features/pomodoro.md), [features/bad-habits.md](features/bad-habits.md) |
| know why something is the way it is | [decisions.md](decisions.md) |
| plan the next phase | [roadmap.md](roadmap.md) |
| look up a term | [glossary.md](glossary.md) |

## Rules

- Everything here is in English, including headings.
- No code listings. Point to the file and say what to look for; the code will
  change and the copy will not.
- One fact lives in one file. If two documents would repeat it, one links to the
  other.
- When behaviour changes, update the file that owns it in the same commit.
- This folder describes the app. Commands, conventions and the quality gate live
  in `../AGENTS.md`; the product pitch lives in `../README.md`.

## Related

- `../AGENTS.md` — how to work in this repository
- `../README.md` — what the app is
- Obsidian vault, `06 - Projects/201_IDLE/Description.md` — owner-facing summary
