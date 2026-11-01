# Decisions

Architecture decisions that constrain the code. One entry per decision: what was
chosen, why, and what it costs.

A decision that is still open belongs in the feature document under "Open
questions", not here.

## Format

```md
## YYYY-MM-DD — Title

- **Decision:** what is now true.
- **Why:** the reason that made it win.
- **Cost:** what it makes harder.
```

## 2026-06-27 — Backup is versioned JSON

- **Decision:** the backup is one JSON file with `schemaVersion`, `appVersion`
  and one array per table. Saving and loading go through the file picker.
- **Why:** readable, debuggable, and tolerant to schema drift — a field can gain
  a default, a section can be skipped.
- **Cost:** a full copy in memory; attachments would force a container format
  later.

## 2026-06-27 — Restore replaces whole sections

- **Decision:** restore deletes and reinserts each selected section. There is no
  merge.
- **Why:** merge logic across ten tables is a source of silent corruption, and
  the realistic scenario is moving to a new device.
- **Cost:** partial recovery of a single row is impossible; the user must pick
  sections.

## 2026-06-27 — Settings are not backed up

- **Decision:** theme, font, locale and toolbar layout stay out of the file.
- **Why:** they are device preferences, not user data.
- **Cost:** a new device starts with defaults.

## Standing decisions

Undated because they predate the log. Do not reverse one without an entry above.

- **Riverpod only.** No `ChangeNotifier`, no BLoC: one state mechanism keeps the
  data flow predictable.
- **Drift for storage.** Typed queries and reactive streams out of the box;
  `build_runner` regenerates the glue.
- **Hand-written localisation.** A plain `AppLocalizations` class with `en` and
  `ru` maps, no ARB and no `intl` codegen. Costs a getter per string, buys
  compile-time safety and no toolchain step.
- **Springs, not durations.** Spatial animation uses `SpringSimulation` with
  overshoot; fixed curves are reserved for trivial cases.
- **Feature-first layout.** A module owns its models, repository, providers and
  UI; cross-feature behaviour moves to `core` or `shared`.
