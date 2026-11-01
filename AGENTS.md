# AGENTS.md — IDLE App

## Quick start

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # after adding Drift tables
flutter analyze                                              # lint + typecheck
flutter test                                                 # run tests
flutter run                                                  # launch on device/emulator
```

Always run `flutter analyze` before committing. Fix all analysis errors.

## Project structure

```
lib/
├── core/              # Shared infrastructure
│   ├── backup/        # JSON export and import
│   ├── database/      # Drift schema + generated code
│   ├── localization/  # AppLocalizations (en, ru)
│   ├── router/        # GoRouter config + tab shell
│   ├── settings/      # SharedPreferences + providers
│   ├── theme/         # Material 3 theme
│   └── providers/     # app-wide providers
├── features/          # Feature modules, one folder each
│   ├── bad_habits/
│   ├── habits/
│   ├── home/          # Dashboard
│   ├── pomodoro/
│   ├── settings/
│   ├── stats/
│   └── todo/
├── shared/
│   └── widgets/       # widgets used by two or more features
└── main.dart          # Entrypoint
```

## Architecture notes

Architecture, navigation, the data model and the design system are documented in
[`docs/`](docs/README.md). Read the file that owns the area you are about to
touch instead of re-deriving it from code.

`docs/` is the only place for explanations in this repository. A behaviour
change updates the matching file in the same commit.

## Code style & conventions

### Dart/Flutter style

- **Comments**: use `// ── Section Title ──` for section dividers. Keep comments sparse and semantic — no boilerplate doc comments on widgets, no TODO/FIXME. Use `///` only for public API docs on exported classes.
- **Widget hierarchy**:
  - Screen-level: `ConsumerStatefulWidget` + `ConsumerState` (holds UI state: search, filter, drag).
  - Reusable sub-widgets needing Riverpod: `ConsumerWidget`.
  - Animation controllers / raw pointer handlers: plain `StatefulWidget`.
  - Stateless: `StatelessWidget`.
- **Naming**: camelCase vars/methods/files, PascalCase classes, `_` private prefix on everything non-exported. Files: `snake_case.dart`.
- **Imports**: three blocks separated by blank lines — (1) `dart:` / Flutter SDK, (2) third-party packages, (3) relative project imports (`core/` then feature-specific).
- **`const` constructors** + `super.key` on all widgets. Named `required` params on private widgets.
- **Theme**: always grab `final colorScheme = Theme.of(context).colorScheme;` then use `colorScheme.primary`, `.onSurfaceVariant`, `.error`, etc. Text via `Theme.of(context).textTheme.xxx?.copyWith(...)`.
- **Localization**: all user-facing strings through `AppLocalizations.of(context).xxx`.
- **Async data**: always `.when(data: ..., error: ..., loading: ...)`.
- **Bottom sheets**: `showModalBottomSheet` with `useSafeArea: true`, `isScrollControlled: true`, `StatefulBuilder`, keyboard-aware padding.
- **Empty states**: icon + title + hint, using `colorScheme.onSurfaceVariant.withValues(alpha: 0.4)` / `0.6`.

### UI consistency

**Before creating any new widget or screen, study existing ones.** Match the design language, layout patterns, spacing, typography, and color usage. Extract shared widgets to `lib/shared/widgets/` when a pattern appears in 2+ features.

Current UI patterns to replicate:
- `Card` with `BorderRadius.circular(12)`, `margin: EdgeInsets.only(bottom: 4/6/8)`
- `InkWell` with matching `borderRadius` for tappable cards
- `FloatingActionButton.extended` with `heroTag` for creation
- Same `_tileColors` (9-color palette) and `_habitIcon` / `_iconData` mapping across home + habits
- `Scaffold` + `AppBar` at every screen
- `const` constructors, `super.key`

### Animation — M3 Expressive (see [`docs/design-system.md`](docs/design-system.md))

**Always use spring physics** (`SpringSimulation` + `SpringDescription`) instead of fixed-duration curves:
- **Spatial** (position, size, rotation, borderRadius): spring with overshoot — `stiffness: 350, damping: 22`
- **Effects** (color, opacity): critical damping, no overshoot — `stiffness: 350, damping: 35`
- Use **separate** `AnimationController`s for spatial vs effect properties when they change simultaneously.
- `Curves.easeOut*` with fixed duration is allowed only for simple `AnimatedX` widgets (label expand, simple fades).

## Documentation

**Always keep docs in sync with code.** When you add/modify:

- A feature → update the corresponding `docs/features/<name>.md`
- Data model → update `docs/data-model.md`
- Architecture / navigation → update `docs/architecture.md`
- Design / theming / motion → update `docs/design-system.md`
- A significant technical decision → add an entry to `docs/decisions.md`
- A phase or the module state → update `docs/roadmap.md`

Doc files carry no front matter; they are plain Markdown for agents.

## Professional practices

- **Commit hygiene**: one concern per commit. Write descriptive messages in repo style. Stage only intended files — never commit secrets, keys, or `*.g.dart` if the generator produces them.
- **Before committing**: review `git status`, `git diff`, `git log --oneline -10`. Run `flutter analyze` and fix all issues.
- **Tests**: the codebase has minimal tests (`test/widget_test.dart`). Add tests when modifying business logic (esp. streak calculation, date logic, repository queries).
- **Avoid magic numbers**: use `static const` with descriptive names (`_revealThreshold = 60.0`).
- **No `print()`** in production code. Use debug logging only during active development.
- **Keep methods short** (ideally < 30 lines). Extract private helpers for readability.
- **Symmetric widget code**: if two features need similar UI, extract a shared widget rather than duplicating.

## Vault context

The owner keeps product notes in an Obsidian vault. The vault is the source for
*what* the project is and *why*; this repository is the source for *how*.

| Read | Path (relative to `$HOME`) |
|---|---|
| Intent, scope, current state | `Documents/Obsidian/kernel.v02/06 - Projects/101_IDLE/Description.md` |
| Owner's ideas and backlog | `Documents/Obsidian/kernel.v02/06 - Projects/101_IDLE/Ideas.md` |
| Work log | `Documents/Obsidian/kernel.v02/06 - Projects/101_IDLE/Sessions.md` |

Rules:

- At the start of a session, read `Description.md` and the last two entries of
  `Sessions.md`. Do not ask the owner to repeat what is already written there.
- `Ideas.md` is read-only. Never rewrite, reorder or delete entries.
- At the end of a session, append one entry to `Sessions.md` before its
  `## Related` section, in the existing format: `## YYYY-MM-DD — title`, then
  `Done`, `Decided`, `Next`, one line each, in Russian, short.
- Do not edit anything else in the vault. It has its own agent and its own
  standards.
- `docs/` in the vault is a symlink back to this repository. Nothing is written
  through it.

## Backup checklist

Adding a table or a column affects the backup. The contract and the step list
live in [`docs/features/backup.md`](docs/features/backup.md) — follow it before
committing a schema change.

## Commands reference

| Command | Purpose |
|---------|---------|
| `flutter analyze` | Lint + typecheck (single command) |
| `dart run build_runner build --delete-conflicting-outputs` | Regenerate Drift `.g.dart` files |
| `flutter test` | Run all tests |
| `flutter run` | Build and run on connected device |
