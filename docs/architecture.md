# Architecture

How the app is put together and where a change belongs.

## Shape

Feature-first: every user-facing module owns its models, queries, providers and
screens. Shared infrastructure sits in `lib/core`, reusable widgets in
`lib/shared`.

```text
lib/
├── core/
│   ├── database/      Drift schema, generated code, migrations
│   ├── router/        GoRouter config and the shell
│   ├── settings/      SharedPreferences and their providers
│   ├── theme/         Material 3 theme
│   └── localization/  AppLocalizations
├── features/          one folder per module
├── shared/widgets/    widgets used by two or more features
└── main.dart
```

## Layers

| Layer | Lives in | Knows about | Never does |
|---|---|---|---|
| UI | `features/*/ui`, `shared/widgets` | providers | touches the database |
| Providers | `features/*/providers` | repositories | builds widgets |
| Repository | `features/*/repository` | Drift DAO | reads `BuildContext` |
| Database | `core/database` | nothing else | contains business rules |

Dependencies point down only. `Task` and the other domain models are known to
every layer; everything else stays inside its layer.

## Module anatomy

Every feature follows the same four folders — `models`, `repository`,
`providers`, `ui`. If a module is missing one of them, it is either a stub or
the logic leaked somewhere it does not belong.

`core` holds the cross-cutting pieces: database, theme, router, settings,
localization. Nothing in `core` imports a feature.

## State flow

Reads are streams: the repository exposes Drift `watch()` queries, a provider
wraps them in `StreamProvider`, and the screen renders `.when(data, error,
loading)`. A write goes through the repository and the stream re-emits; there is
no manual cache invalidation.

Rules that follow from this:

- Never call the database from a widget.
- Never keep a second copy of query results in a `StateProvider`.
- A screen that needs several streams may combine them in one provider, but the
  underlying queries stay in the repository.
- All user-facing async states are handled: `data`, `error`, `loading`. No bare
  `.value!`.

## Navigation

`GoRouter` wraps every screen in one shell: a pill toolbar plus a FAB. The shell
is persistent, the body swaps.

| Path | Screen |
|---|---|
| `/home` | dashboard |
| `/tasks` | task list |
| `/habits` | habit list |
| `/projects`, `/pomodoro`, `/addictions`, `/stats` | stubs |
| `/settings` | settings |
| `/tasks/:id`, `/habits/:id` | detail screens |
| `/tasks/categories` | category manager |
| `/settings/*` | settings sub-routes |

- Tab switch uses `context.go()` with a push-style transition: the old screen is
  captured as an image and slides out while the new one slides in. Only one live
  widget is in the tree during the animation.
- Detail screens use `context.push()` with a standard slide from the right.
- The toolbar and FAB are user-configurable in `/settings/navbar`: drag to
  reorder, five toolbar slots, the rest overflow into the FAB menu.
- `ShellController.goToTab(index)` is how a screen (the dashboard) switches tabs.
- Navigating to the route you are already on is a no-op: compare the current
  route before starting a transition, otherwise the screen animates into
  itself.

Implementation: `lib/core/router/app_router.dart`.

## Localization

`AppLocalizations` is a hand-written class with one getter per string, English
and Russian. There is no ARB toolchain and no `intl` code generation — do not
add one without a decision.

- Every user-facing string goes through `AppLocalizations.of(context)`.
- A new string means two getters, `en` and `ru`, in the same commit.
- The delegate's `shouldReload` must stay `true` so a locale change applies
  without a restart.
- The locale is stored through `SettingsService` under the `locale` key.

## Settings

`SharedPreferences` behind `SettingsService`, exposed as providers. Settings are
device preferences, not user data: they are deliberately outside the backup.

## Invariants

- One feature never imports another feature's internals; shared behaviour moves
  to `core` or `shared`.
- The database is the only source of truth for user data.
- The theme is read through `Theme.of(context)`, never hard-coded colours.
- Dates are stored in UTC and converted to local time at the edge; see
  [features/habits.md](features/habits.md) for the streak edge cases.
