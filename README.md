# IDLE — Unified Productivity Suite

A local-first, privacy-focused productivity app built with Flutter. Combines tasks, habits, pomodoro timer, dashboard, and stats into one cohesive experience.

## Features

- **Tasks** — Full-featured todo list with categories, subtasks, search, and filters
- **Habits** — Track habits with GitHub-style heatmap, sparklines, and streak tracking
- **Dashboard** — Swipeable tiles show task previews, habit progress, and streak badges
- **Pomodoro** — Timer with session tracking (in development)
- **Projects** — Project-based task organization (in development)
- **Addictions** — Bad habit tracking (in development)
- **Stats** — Aggregated insights across all modules (planned)
- **Material You** — Dynamic color theming with AMOLED mode and custom fonts
- **Nav bar** — Drag-and-drop toolbar and FAB customization
- **Localization** — English and Russian, hand-written, one place to add a language

## Tech stack

| Layer | Tech |
|-------|------|
| Framework | Flutter 3.44+ / Dart 3.12+ |
| State | Riverpod (`flutter_riverpod`) |
| DB | Drift (SQLite) with `build_runner` code-gen |
| Router | GoRouter with ShellRoute + custom toolbar |
| Settings | SharedPreferences |
| Theme | Material You via `dynamic_color` |

## Quick start

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter gen-l10n
flutter run
```

## Project structure

```
lib/
├── core/              # Database, router, settings, theme, localization
├── features/          # Feature modules (todo, habits, home, pomodoro, ...)
├── l10n/              # ARB localization files
└── main.dart          # Entrypoint
```

See `AGENTS.md` for conventions and commands, and [`docs/`](docs/README.md) for
architecture, data model and feature contracts.
