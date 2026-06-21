import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/settings/settings_providers.dart';
import '../../habits/models/habit.dart';
import '../../habits/providers/habit_providers.dart';
import '../../habits/repository/habit_repository.dart';
import '../../habits/widgets/habit_sparkline.dart';
import '../../todo/models/task.dart';
import '../../todo/providers/todo_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final sections = ref.watch(dashboardSectionsProvider);

    final now = DateTime.now();
    final hour = now.hour;
    final greeting = switch (hour) {
      < 12 => l10n.greetingMorning,
      < 17 => l10n.greetingAfternoon,
      _ => l10n.greetingEvening,
    };

    const dayNames = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
    ];
    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    final dateStr =
        '${dayNames[now.weekday - 1]}, ${monthNames[now.month - 1]} ${now.day}';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              greeting,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text(
              dateStr,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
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
                      size: 64, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3)),
                  const SizedBox(height: 12),
                  Text('No widgets',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 8),
                  Text('Tap + to add widgets',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6))),
                ],
              ),
            )
          : ReorderableListView.builder(
              padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 80),
              itemCount: sections.length + 1,
              onReorderItem: (oldIndex, newIndex) {
                ref.read(dashboardSectionsProvider.notifier).reorder(oldIndex, newIndex);
              },
              buildDefaultDragHandles: false,
              proxyDecorator: (child, _, _) => Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(12),
                child: child,
              ),
              itemBuilder: (_, index) {
                if (index == sections.length) {
                  return _AddWidgetButton(key: const ValueKey('__add__'), ref: ref);
                }

                final section = sections[index];
                return _DashboardSectionWrapper(
                  key: ValueKey(section),
                  section: section,
                  ref: ref,
                );
              },
            ),
    );
  }
}

class _DashboardSectionWrapper extends StatelessWidget {
  final DashboardSection section;
  final WidgetRef ref;

  const _DashboardSectionWrapper({
    super.key,
    required this.section,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Column(
          children: [
            // Drag handle + title + delete
            Padding(
              padding: const EdgeInsets.only(left: 4, right: 4, top: 4),
              child: Row(
                children: [
                  ReorderableDragStartListener(
                    index: ref.read(dashboardSectionsProvider).indexOf(section),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(Icons.drag_handle, color: colorScheme.onSurfaceVariant),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(section.icon, size: 18, color: colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(_sectionTitle(section),
                      style: Theme.of(context).textTheme.titleSmall),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.close, size: 18, color: colorScheme.onSurfaceVariant),
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      ref.read(dashboardSectionsProvider.notifier).remove(section);
                    },
                  ),
                ],
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: _buildContent(context),
            ),
          ],
        ),
      ),
    );
  }

  String _sectionTitle(DashboardSection s) {
    return switch (s) {
      DashboardSection.tasks => 'Tasks',
      DashboardSection.habits => 'Habits',
      DashboardSection.settings => 'Settings',
    };
  }

  Widget _buildContent(BuildContext context) {
    return switch (section) {
      DashboardSection.tasks => _TodayTasksSection(ref: ref),
      DashboardSection.habits => _HabitsSection(ref: ref),
      DashboardSection.settings => _SettingsSectionCard(),
    };
  }
}

class _AddWidgetButton extends StatelessWidget {
  final WidgetRef ref;

  const _AddWidgetButton({super.key, required this.ref});

  @override
  Widget build(BuildContext context) {
    final available = ref.watch(dashboardSectionsProvider.notifier).available;
    if (available.isEmpty) return const SizedBox.shrink();

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: OutlinedButton.icon(
          onPressed: () => _showAddSheet(context, ref),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add widget'),
        ),
      ),
    );
  }

  void _showAddSheet(BuildContext context, WidgetRef ref) {
    final available = ref.read(dashboardSectionsProvider.notifier).available;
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
      DashboardSection.settings => 'Settings',
    };
  }
}

// ── Today Tasks ──

class _TodayTasksSection extends ConsumerWidget {
  final WidgetRef ref;

  const _TodayTasksSection({required this.ref});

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
            final today = DateTime.now();
            final todayStart = DateTime(today.year, today.month, today.day);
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
                    style: TextStyle(color: colorScheme.onSurfaceVariant)),
              );
            }

            final completed = todayTasks.where((t) => t.isCompleted).length;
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
              onChanged: (_) => ref.read(taskActionsProvider).toggle(task.id),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              task.title,
              style: TextStyle(
                decoration: task.isCompleted ? TextDecoration.lineThrough : null,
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

  const _HabitsSection({required this.ref});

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
                    style: TextStyle(color: colorScheme.onSurfaceVariant)),
              );
            }

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.1,
              ),
              itemCount: habits.length,
              itemBuilder: (_, index) {
                final habit = habits[index];
                return _DashboardHabitCard(habit: habit, ref: ref);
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

class _DashboardHabitCard extends ConsumerWidget {
  final Habit habit;
  final WidgetRef ref;

  const _DashboardHabitCard({
    required this.habit,
    required this.ref,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = habit.colorValue;
    final streak = ref.watch(habitStreakProvider(habit.id));
    final isCompleted = ref.watch(habitTodayStatusProvider(habit.id));
    final logs = ref.watch(habitLogsProvider(habit.id)).valueOrNull ?? [];

    return Card(
      color: colorScheme.surfaceContainerLow,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/habits/${habit.id}'),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(_iconData(habit.icon ?? 'favorite'),
                        color: color, size: 16),
                  ),
                  const Spacer(),
                  if (streak > 0)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.local_fire_department,
                            size: 12,
                            color: streak >= 7
                                ? Colors.deepOrange
                                : Colors.orange),
                        const SizedBox(width: 1),
                        Text('$streak',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: streak >= 7
                                    ? Colors.deepOrange
                                    : Colors.orange)),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(habit.name,
                  style: Theme.of(context).textTheme.labelMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              const Spacer(),
              HabitSparkline(
                completedDates: HabitRepository.completedDates(logs),
                color: color,
                days: 14,
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                height: 28,
                child: FilledButton.tonal(
                  onPressed: () =>
                      ref.read(habitActionsProvider).toggleToday(habit.id),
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

// ── Settings Card ──

class _SettingsSectionCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        ListTile(
          dense: true,
          leading: Icon(Icons.language, color: colorScheme.primary, size: 20),
          title: const Text('Language', style: TextStyle(fontSize: 14)),
          trailing: const Icon(Icons.chevron_right, size: 18),
          onTap: () => context.push('/settings'),
        ),
        ListTile(
          dense: true,
          leading:
              Icon(Icons.palette_outlined, color: colorScheme.primary, size: 20),
          title: const Text('Personalization', style: TextStyle(fontSize: 14)),
          trailing: const Icon(Icons.chevron_right, size: 18),
          onTap: () => context.push('/settings'),
        ),
        ListTile(
          dense: true,
          leading: Icon(Icons.developer_mode, color: colorScheme.primary, size: 20),
          title: const Text('Developer', style: TextStyle(fontSize: 14)),
          trailing: const Icon(Icons.chevron_right, size: 18),
          onTap: () => context.push('/settings'),
        ),
      ],
    );
  }
}
