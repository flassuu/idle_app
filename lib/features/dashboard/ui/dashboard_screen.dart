import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/settings/app_clock.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/settings/settings_providers.dart';
import '../../habits/models/habit.dart';
import '../../habits/providers/habit_providers.dart';
import '../../habits/repository/habit_repository.dart';
import '../../habits/widgets/week_row.dart';
import '../../todo/models/task.dart';
import '../../todo/providers/todo_providers.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _editMode = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final sections = ref.watch(dashboardSectionsProvider);
    final now = ref.watch(appClockNowProvider);

    final hour = now.hour;
    final greeting = switch (hour) {
      < 12 => l10n.greetingMorning,
      < 17 => l10n.greetingAfternoon,
      _ => l10n.greetingEvening,
    };

    const dayNames = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday',
      'Sunday'
    ];
    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June', 'July',
      'August', 'September', 'October', 'November', 'December'
    ];
    final dateStr =
        '${dayNames[now.weekday - 1]}, ${monthNames[now.month - 1]} ${now.day}';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(greeting,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold)),
            Text(dateStr,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: sections.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.widgets_outlined,
                      size: 64,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3)),
                  const SizedBox(height: 12),
                  Text('No widgets',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _showAddSheet(context),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add widget'),
                  ),
                ],
              ),
            )
          : Stack(
              children: [
                ReorderableListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: sections.length,
                  onReorderItem: (oldIndex, newIndex) {
                    ref
                        .read(dashboardSectionsProvider.notifier)
                        .reorder(oldIndex, newIndex);
                  },
                  buildDefaultDragHandles: false,
                  proxyDecorator: (child, _, _) => Transform(
                    transform: Matrix4.diagonal3Values(1.05, 1.05, 1.0)
                      ..rotateZ(0.02),
                    child: Material(
                      elevation: 12,
                      borderRadius: BorderRadius.circular(12),
                      child: child,
                    ),
                  ),
                  itemBuilder: (_, index) {
                    final section = sections[index];
                    return _DashboardSectionWrapper(
                      key: ValueKey(section),
                      section: section,
                      now: now,
                      editMode: _editMode,
                      onLongPress: () {
                        HapticFeedback.mediumImpact();
                        setState(() => _editMode = !_editMode);
                      },
                      onDelete: () => ref
                          .read(dashboardSectionsProvider.notifier)
                          .remove(section),
                      ref: ref,
                    );
                  },
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 16,
                  child: _AddWidgetButton(ref: ref),
                ),
              ],
            ),
    );
  }

  void _showAddSheet(BuildContext context) {
    final available = ref.read(dashboardSectionsProvider.notifier).available;
    if (available.isEmpty) return;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Add widget',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            ...available.map((s) => ListTile(
                  leading: Icon(s.icon),
                  title: Text(_title(s)),
                  onTap: () {
                    ref.read(dashboardSectionsProvider.notifier).add(s);
                    Navigator.of(ctx).pop();
                  },
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  String _title(DashboardSection s) {
    return switch (s) {
      DashboardSection.tasks => 'Tasks',
      DashboardSection.habits => 'Habits',
    };
  }
}

class _DashboardSectionWrapper extends StatelessWidget {
  final DashboardSection section;
  final DateTime now;
  final bool editMode;
  final VoidCallback onLongPress;
  final VoidCallback onDelete;
  final WidgetRef ref;

  const _DashboardSectionWrapper({
    super.key,
    required this.section,
    required this.now,
    required this.editMode,
    required this.onLongPress,
    required this.onDelete,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: GestureDetector(
          onLongPress: onLongPress,
          child: Column(
            children: [
              if (editMode)
                Padding(
                  padding: const EdgeInsets.only(left: 4, right: 4, top: 4),
                  child: Row(
                    children: [
                      ReorderableDragStartListener(
                        index: ref
                            .read(dashboardSectionsProvider)
                            .indexOf(section),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Icon(Icons.drag_handle,
                              color: colorScheme.onSurfaceVariant),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(section.icon,
                          size: 18, color: colorScheme.primary),
                      const SizedBox(width: 8),
                      Text(_sectionTitle(section),
                          style: Theme.of(context).textTheme.titleSmall),
                      const Spacer(),
                      IconButton(
                        icon: Icon(Icons.close,
                            size: 18,
                            color: colorScheme.onSurfaceVariant),
                        onPressed: onDelete,
                      ),
                    ],
                  ),
                ),
              Padding(
                padding:
                    EdgeInsets.fromLTRB(12, editMode ? 0 : 12, 12, 12),
                child: _buildContent(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _sectionTitle(DashboardSection s) {
    return switch (s) {
      DashboardSection.tasks => 'Tasks',
      DashboardSection.habits => 'Habits',
    };
  }

  Widget _buildContent(BuildContext context) {
    return switch (section) {
      DashboardSection.tasks => _TodayTasksSection(ref: ref, now: now),
      DashboardSection.habits => _HabitsSection(ref: ref, now: now),
    };
  }
}

class _AddWidgetButton extends StatelessWidget {
  final WidgetRef ref;

  const _AddWidgetButton({required this.ref});

  @override
  Widget build(BuildContext context) {
    final available =
        ref.watch(dashboardSectionsProvider.notifier).available;
    if (available.isEmpty) return const SizedBox.shrink();

    return Center(
      child: OutlinedButton.icon(
        onPressed: () => _showAddSheet(context),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Add widget'),
      ),
    );
  }

  void _showAddSheet(BuildContext context) {
    final available =
        ref.read(dashboardSectionsProvider.notifier).available;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Add widget',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            ...available.map((s) => ListTile(
                  leading: Icon(s.icon),
                  title: Text(_title(s)),
                  onTap: () {
                    ref.read(dashboardSectionsProvider.notifier).add(s);
                    Navigator.of(ctx).pop();
                  },
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  String _title(DashboardSection s) {
    return switch (s) {
      DashboardSection.tasks => 'Tasks',
      DashboardSection.habits => 'Habits',
    };
  }
}

// ── Today Tasks ──

class _TodayTasksSection extends ConsumerWidget {
  final WidgetRef ref;
  final DateTime now;

  const _TodayTasksSection({required this.ref, required this.now});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final tasksAsync = ref.watch(todayTasksProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        tasksAsync.when(
          data: (tasks) {
            final todayStart = DateTime(now.year, now.month, now.day);
            final todayEnd = todayStart.add(const Duration(days: 1));

            final todayTasks = tasks.where((t) {
              if (t.dueDate == null) return true;
              return t.dueDate!.isAfter(todayStart) &&
                  t.dueDate!.isBefore(todayEnd);
            }).toList();

            if (todayTasks.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(l10n.noTasks,
                    style:
                        TextStyle(color: colorScheme.onSurfaceVariant)),
              );
            }

            final completed =
                todayTasks.where((t) => t.isCompleted).length;
            return Column(
              children: [
                LinearProgressIndicator(
                  value: completed / todayTasks.length,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 6),
                Text('$completed/${todayTasks.length} completed',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant)),
                const SizedBox(height: 8),
                ...todayTasks.take(5).map(
                      (task) => _DashboardTaskTile(task: task, ref: ref),
                    ),
              ],
            );
          },
          error: (e, _) => Text('Error: $e'),
          loading: () => const LinearProgressIndicator(),
        ),
      ],
    );
  }
}

class _DashboardTaskTile extends ConsumerWidget {
  final Task task;
  final WidgetRef ref;

  const _DashboardTaskTile({required this.task, required this.ref});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            height: 24,
            width: 24,
            child: Checkbox(
              value: task.isCompleted,
              onChanged: (_) =>
                  ref.read(taskActionsProvider).toggle(task.id),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              task.title,
              style: TextStyle(
                decoration: task.isCompleted
                    ? TextDecoration.lineThrough
                    : null,
                color: task.isCompleted
                    ? colorScheme.onSurfaceVariant
                    : colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Habits ──

class _HabitsSection extends ConsumerWidget {
  final WidgetRef ref;
  final DateTime now;

  const _HabitsSection({required this.ref, required this.now});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final habitsAsync = ref.watch(habitListProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        habitsAsync.when(
          data: (habits) {
            if (habits.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text('No habits yet',
                    style:
                        TextStyle(color: colorScheme.onSurfaceVariant)),
              );
            }

            return LayoutBuilder(
              builder: (_, constraints) {
                final tileWidth = (constraints.maxWidth - 8) / 2;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: habits
                      .map((h) => SizedBox(
                            width: tileWidth,
                            child: _DashboardHabitTile(
                                habit: h, now: now, ref: ref),
                          ))
                      .toList(),
                );
              },
            );
          },
          error: (e, _) => Text('Error: $e'),
          loading: () => const LinearProgressIndicator(),
        ),
      ],
    );
  }
}

class _DashboardHabitTile extends ConsumerWidget {
  final Habit habit;
  final DateTime now;
  final WidgetRef ref;

  const _DashboardHabitTile({
    required this.habit,
    required this.now,
    required this.ref,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = habit.colorValue;
    final streak = ref.watch(habitStreakProvider(habit.id));
    final isCompleted = ref.watch(habitTodayStatusProvider(habit.id));
    final logs = ref.watch(habitLogsProvider(habit.id)).valueOrNull ?? [];
    final completedDates = HabitRepository.completedDates(logs);

    return Card(
      color: colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(_iconData(habit.icon ?? 'favorite'),
                      color: color, size: 14),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(habit.name,
                      style: Theme.of(context).textTheme.labelSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
                if (streak > 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: streak >= 7
                            ? Colors.deepOrange.withValues(alpha: 0.5)
                            : Colors.orange.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.local_fire_department,
                            size: 10,
                            color: streak >= 7
                                ? Colors.deepOrange
                                : Colors.orange),
                        const SizedBox(width: 1),
                        Text('$streak',
                            style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                color: streak >= 7
                                    ? Colors.deepOrange
                                    : Colors.orange)),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            WeekRow(
              completedDates: completedDates,
              color: color,
              now: now,
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              height: 26,
              child: FilledButton.tonal(
                onPressed: () =>
                    ref.read(habitToggleTodayProvider)(habit.id),
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  backgroundColor: isCompleted
                      ? Colors.green.withValues(alpha: 0.15)
                      : null,
                ),
                child: Text(
                  isCompleted ? 'Done' : 'Mark done',
                  style: TextStyle(
                      fontSize: 11,
                      color: isCompleted ? Colors.green : null),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconData(String name) {
    return switch (name) {
      'favorite' => Icons.favorite,
      'thumb_up' => Icons.thumb_up,
      'star' => Icons.star,
      'bolt' => Icons.bolt,
      'directions_run' => Icons.directions_run,
      'menu_book' => Icons.menu_book,
      'water_drop' => Icons.water_drop,
      'bedtime' => Icons.bedtime,
      'coffee' => Icons.coffee,
      'fitness_center' => Icons.fitness_center,
      'self_improvement' => Icons.self_improvement,
      'health_and_safety' => Icons.health_and_safety,
      _ => Icons.favorite,
    };
  }
}
