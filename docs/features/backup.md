# Backup and restore

Full export and import of user data as a single JSON file.

Settings — theme, font, locale, toolbar layout — are deliberately excluded. They
are device preferences, not data, and a user picks them per device.

## Format

```json
{
  "schemaVersion": 1,
  "appVersion": "1.0.0+1",
  "exportedAt": "2026-06-27T12:00:00.000Z",
  "data": {
    "categories": [],
    "tasks": [],
    "subTasks": [],
    "habits": [],
    "habitLogs": [],
    "badHabits": [],
    "badHabitLogs": [],
    "projects": [],
    "projectSubTasks": [],
    "pomodoroSessions": []
  }
}
```

Each section is a flat array of rows. Enums are integers (their index), dates are
ISO 8601 strings, optional fields are omitted rather than nulled.

## Compatibility

| Case | Behaviour |
|---|---|
| older file, missing section | section is skipped, existing data untouched |
| older file, missing field | field takes its default |
| unknown section | ignored silently |
| `schemaVersion` newer than the app | rejected; the user is told to update |
| malformed JSON | rejected with an error, nothing is written |

## Restore

Restore is a replacement, not a merge: the selected sections are deleted and
inserted from the file, in foreign-key order, with their original ids.

1. The user picks a file.
2. A preview shows metadata and one checkbox per section with item counts.
3. Only checked sections are replaced.
4. Import runs in one transaction; a failure rolls everything back.

Restoring never touches a section that was not selected, and never touches
settings.

## Files

- `lib/core/backup/backup_service.dart` — export, import, section registry
- `lib/core/backup/backup_schema.dart` — section keys, titles, schema version
- `lib/features/settings/ui/backup_restore_screen.dart` — UI

## Rules

- A new table means a new section in `backup_schema.dart` and one export/import
  pair. The restore screen picks it up automatically.
- Bump `currentSchemaVersion` only for a structural change, not for a new table
  in an existing section.
- Foreign keys: insert parents before children, delete children before parents.
- After changing the schema, test export → wipe → restore → verify.
