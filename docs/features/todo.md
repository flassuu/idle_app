# Todo

The task module: the base every other module writes into.

## Data

`Task`, `SubTask`, `Category`. Fields are in [../data-model.md](../data-model.md).

A task can be one of three kinds:

| Kind | Marked by | Behaviour |
|---|---|---|
| plain | — | created and closed by the user |
| recurring | `isRecurring` + `recurringRule` | closed → a copy is created for the next date |
| from a habit | `isFromHabit` + `habitId` | created automatically, closed together with the habit log |

A habit-generated task cannot be deleted on its own. Deleting the task would
leave the habit log and the day out of sync; the user manages it through the
habit instead.

## Rules

- Subtasks order is explicit (`sortOrder`) and reordering rewrites it for the
  whole task, not just the moved row.
- Deleting a task deletes its subtasks. There is no orphan subtask.
- Completing a recurring task sets `endDate` if the rule has one, and stops
  generating copies after it.
- Categories are optional; a task without one groups under "Uncategorised".
- `dueDate` drives the dashboard "today" section. A task without a due date is
  not "today", it is backlog.
- Filtering happens in the repository; the screen does not filter a full list.

## Screens

| Route | Screen | Contents |
|---|---|---|
| `/tasks` | list | search, category filters, grouping by date |
| `/tasks/:id` | detail | fields, subtasks, recurring rule |
| `/tasks/categories` | categories | colour, icon, order |

Swipe on a list row completes or deletes; the FAB opens the create sheet.

## Files

- `lib/features/todo/models/` — domain models and `RecurringRule`
- `lib/features/todo/repository/` — queries, recurring logic, habit sync
- `lib/features/todo/providers/` — streams and actions
- `lib/features/todo/ui/`

## Invariants

- A write goes through the repository; the stream re-emits.
- Recurring and habit logic live in the repository, never in a widget.
- A task that came from a habit always has a matching `habitId`.
