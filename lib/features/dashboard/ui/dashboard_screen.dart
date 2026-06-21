import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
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
    final tasksAsync = ref.watch(todayTasksProvider);
    final habitsAsync = ref.watch(habitListProvider);

    final hour = DateTime.now().hour;
    final greeting = switch (hour) {
      < 12 => l10n.greetingMorning,
      < 17 => l10n.greetingAfternoon,
      _ => l10n.greetingEvening,
    };

    final now = DateTime.now();
    final dateStr = '${now.day}.${now.month}.${now.year}';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              greeting,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              dateStr,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _TodayTasksSection(tasksAsync: tasksAsync, ref: ref),
          const SizedBox(height: 16),
          _HabitsSection(habitsAsync: habitsAsync, ref: ref),
          const SizedBox(height: 16),
          _SettingsSection(),
        ],
      ),
    );
  }
}

class _TodayTasksSection extends ConsumerWidget {
  final AsyncValue<List<Task>> tasksAsync;
  final WidgetRef ref;

  const _TodayTasksSection({
    required this.tasksAsync,
    required this.ref,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.checklist, color: colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  l10n.tasks,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => context.go('/tasks'),
                  child: const Text('See all'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            tasksAsync.when(
              data: (tasks) {
                final today = DateTime.now();
                final todayStart =
                    DateTime(today.year, today.month, today.day);
                final todayEnd = todayStart.add(const Duration(days: 1));

                final todayTasks = tasks.where((t) {
                  if (t.dueDate == null) return true;
                  return t.dueDate!.isAfter(todayStart) &&
                      t.dueDate!.isBefore(todayEnd);
                }).toList();

                if (todayTasks.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        l10n.noTasks,
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  );
                }

                final completed =
                    todayTasks.where((t) => t.isCompleted).length;
                return Column(
                  children: [
                    LinearProgressIndicator(
                      value: todayTasks.isEmpty
                          ? 0
                          : completed / todayTasks.length,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$completed/${todayTasks.length} completed',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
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
        ),
      ),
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
                decoration:
                    task.isCompleted ? TextDecoration.lineThrough : null,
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

class _HabitsSection extends ConsumerWidget {
  final AsyncValue<List<Habit>> habitsAsync;
  final WidgetRef ref;

  const _HabitsSection({
    required this.habitsAsync,
    required this.ref,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.self_improvement,
                    color: colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  l10n.habits,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => context.go('/habits'),
                  child: const Text('See all'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            habitsAsync.when(
              data: (habits) {
                if (habits.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'No habits yet',
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  );
                }

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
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
        ),
      ),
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
                completedDates:
                    HabitRepository.completedDates(logs),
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

class _SettingsSection extends StatelessWidget {
  const _SettingsSection();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.language, color: colorScheme.primary),
            title: const Text('Language'),
            subtitle: const Text('English / Русский'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showLanguageSheet(context),
          ),
          Divider(height: 1, indent: 16, endIndent: 16),
          ListTile(
            leading: Icon(Icons.info_outline, color: colorScheme.primary),
            title: const Text('About'),
            subtitle: const Text('Version 0.2.0'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showAboutDialog(context),
          ),
        ],
      ),
    );
  }

  void _showLanguageSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Select language',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            ListTile(
              leading: const Icon(Icons.check, color: Colors.transparent),
              title: const Text('English'),
              onTap: () {
                _setLocale(context, const Locale('en'));
                Navigator.of(ctx).pop();
              },
            ),
            ListTile(
              leading: const Icon(Icons.check, color: Colors.transparent),
              title: const Text('Русский'),
              onTap: () {
                _setLocale(context, const Locale('ru'));
                Navigator.of(ctx).pop();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _setLocale(BuildContext context, Locale locale) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Language set to ${locale.languageCode}')),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'IDLE',
      applicationVersion: '0.2.0',
      applicationLegalese: '© 2026 IDLE Team',
    );
  }
}
