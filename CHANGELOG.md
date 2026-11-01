# Changelog

All notable changes to this project are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Versions follow SemVer once the project is tagged; the current app version lives
in `pubspec.yaml`.

## Unreleased

### Added

- `docs/` — technical documentation for agents: architecture, data model, design
  system, feature contracts, decisions, roadmap, glossary.
- `CHANGELOG.md` — this file.

### Changed

- `docs/` is now a real folder in the repository instead of a symlink into the
  Obsidian vault.
- `AGENTS.md` points to `docs/` for explanations and keeps only rules and
  commands.

### Fixed

- The README claimed Spanish localisation via ARB; the app ships English and
  Russian through a hand-written localisation class.
