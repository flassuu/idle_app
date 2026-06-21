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
import '../../todo/models/task.dart';
import '../../todo/providers/todo_providers.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final _scrollController = ScrollController();
  bool _isAddRevealed = false;
  static const _revealThreshold = 60.0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.offset < -_revealThreshold && !_isAddRevealed) {
      HapticFeedback.lightImpact();
      setState(() => _isAddRevealed = true);
    } else if (_scrollController.offset >= 0 && _isAddRevealed) {
      setState(() => _isAddRevealed = false);
    }
  }

  Future<void> _onRefresh() async {
    await Future.delayed(const Duration(milliseconds: 300));
  }

  void _deleteTile(DashboardSection section) {
    final title = _tileTitle(section);
    ref.read(dashboardSectionsProvider.notifier).remove(section);
    HapticFeedback.mediumImpact();

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              ref.read(dashboardSectionsProvider.notifier).add(section);
            },
          ),
          content: Text('"$title" removed'),
        ),
      );
  }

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
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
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
                  Text('No tiles',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _showAddSheet(context),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add tile'),
                  ),
                ],
              ),
            )
          : PrimaryScrollController(
              controller: _scrollController,
              child: RefreshIndicator(
                onRefresh: _onRefresh,
                child: Stack(
                  children: [
                    ReorderableListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                      itemCount: sections.length,
                      buildDefaultDragHandles: true,
                      onReorderItem: (oldIndex, newIndex) {
                        ref
                            .read(dashboardSectionsProvider.notifier)
                            .reorder(oldIndex, newIndex);
                      },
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
                        return _SwipeableTile(
                          key: ValueKey(section),
                          section: section,
                          onDelete: () => _deleteTile(section),
                          onSettings: () => _showTileSettings(section),
                          child: _TileCard(
                            section: section,
                            now: now,
                            ref: ref,
                          ),
                        );
                      },
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 24,
                      child: Center(
                        child: AnimatedOpacity(
                          opacity: _isAddRevealed ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          child: IgnorePointer(
                            ignoring: !_isAddRevealed,
                            child: AnimatedScale(
                              scale: _isAddRevealed ? 1.0 : 0.5,
                              duration: const Duration(milliseconds: 200),
                              child: FilledButton.icon(
                                onPressed: _isAddRevealed
                                    ? () => _showAddSheet(context)
                                    : null,
                                icon: const Icon(Icons.add),
                                label: const Text('Add tile'),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  void _showTileSettings(DashboardSection section) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(section.icon,
                  size: 40, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              Text(_tileTitle(section),
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('Tile settings are under development',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurfaceVariant)),
              const SizedBox(height: 24),
              FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close')),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddSheet(BuildContext context) {
    final available =
        ref.read(dashboardSectionsProvider.notifier).available;
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All tiles are already added')),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Add tile',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            ...available.map((s) => ListTile(
                  leading: Icon(s.icon),
                  title: Text(_tileTitle(s)),
                  subtitle: Text(_tileSubtitle(s)),
                  onTap: () {
                    ref
                        .read(dashboardSectionsProvider.notifier)
                        .add(s);
                    Navigator.pop(ctx);
                  },
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  String _tileTitle(DashboardSection s) {
    return switch (s) {
      DashboardSection.tasks => 'Tasks',
      DashboardSection.habits => 'Habits',
      DashboardSection.pomodoro => 'Pomodoro',
      DashboardSection.badHabits => 'Bad Habits',
      DashboardSection.statistics => 'Statistics',
    };
  }

  String _tileSubtitle(DashboardSection s) {
    return switch (s) {
      DashboardSection.tasks => 'Today\'s tasks',
      DashboardSection.habits => 'Daily tracking',
      DashboardSection.pomodoro => 'Coming soon',
      DashboardSection.badHabits => 'Coming soon',
      DashboardSection.statistics => 'Coming soon',
    };
  }
}

// ── Swipeable Tile (dead zone + haptic + background) ──

class _SwipeableTile extends StatefulWidget {
  final DashboardSection section;
  final Widget child;
  final VoidCallback onDelete;
  final VoidCallback onSettings;

  const _SwipeableTile({
    super.key,
    required this.section,
    required this.child,
    required this.onDelete,
    required this.onSettings,
  });

  @override
  State<_SwipeableTile> createState() => _SwipeableTileState();
}

class _SwipeableTileState extends State<_SwipeableTile>
    with SingleTickerProviderStateMixin {
  double _dragX = 0.0;
  bool _hapticsTriggered = false;
  static const _deadZone = 30.0;
  static const _dismissFraction = 0.4;

  void _onPanUpdate(DragUpdateDetails d) {
    final rawX = _dragX + d.delta.dx;
    final absX = rawX.abs();
    final sign = rawX.sign;

    if (absX <= _deadZone) {
      setState(() => _dragX = rawX);
      return;
    }
    final past = (absX - _deadZone) * 0.55;
    _dragX = sign * (_deadZone + past);
    setState(() {});

    final width = context.size?.width ?? 400;
    final reached = absX > width * _dismissFraction;
    if (reached && !_hapticsTriggered) {
      HapticFeedback.mediumImpact();
      _hapticsTriggered = true;
    } else if (!reached && _hapticsTriggered) {
      _hapticsTriggered = false;
    }
  }

  void _onPanEnd(DragEndDetails d) {
    final width = context.size?.width ?? 400;
    _hapticsTriggered = false;
    if (_dragX.abs() > width * _dismissFraction) {
      if (_dragX < 0) {
        widget.onDelete();
      } else {
        widget.onSettings();
      }
    }
    setState(() => _dragX = 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isRightSwipe = _dragX > 0;
    final absX = _dragX.abs();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        child: Stack(
          children: [
            if (isRightSwipe)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: absX,
                child: Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.only(left: 20),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.settings,
                      color: colorScheme.primary),
                ),
              ),
            if (!isRightSwipe && absX > 0)
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: absX,
                child: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.delete,
                      color: colorScheme.error),
                ),
              ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              transform: Matrix4.translationValues(_dragX, 0, 0),
              child: widget.child,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Tile Card ──

class _TileCard extends StatelessWidget {
  final DashboardSection section;
  final DateTime now;
  final WidgetRef ref;

  const _TileCard({
    required this.section,
    required this.now,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(section.icon,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(_title(),
                    style: Theme.of(context).textTheme.titleSmall),
              ],
            ),
            const SizedBox(height: 8),
            _buildContent(context),
          ],
        ),
      ),
    );
  }

  String _title() {
    return switch (section) {
      DashboardSection.tasks => 'Tasks',
      DashboardSection.habits => 'Habits',
      DashboardSection.pomodoro => 'Pomodoro',
      DashboardSection.badHabits => 'Bad Habits',
      DashboardSection.statistics => 'Statistics',
    };
  }

  Widget _buildContent(BuildContext context) {
    return switch (section) {
      DashboardSection.tasks => _TasksContent(ref: ref, now: now),
      DashboardSection.habits => _HabitsContent(ref: ref, now: now),
      _ => _PlaceholderContent(section: section),
    };
  }
}

// ── Placeholder ──

class _PlaceholderContent extends StatelessWidget {
  final DashboardSection section;
  const _PlaceholderContent({required this.section});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.construction,
            size: 14,
            color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Text('Under development',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    );
  }
}

// ── Tasks Content ──

class _TasksContent extends ConsumerWidget {
  final WidgetRef ref;
  final DateTime now;

  const _TasksContent({required this.ref, required this.now});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final tasksAsync = ref.watch(todayTasksProvider);

    return tasksAsync.when(
      data: (tasks) {
        final todayStart = DateTime(now.year, now.month, now.day);
        final todayEnd = todayStart.add(const Duration(days: 1));
        final todayTasks = tasks.where((t) {
          if (t.dueDate == null) return true;
          return t.dueDate!.isAfter(todayStart) &&
              t.dueDate!.isBefore(todayEnd);
        }).toList();

        if (todayTasks.isEmpty) {
          return Text('No tasks for today',
              style: TextStyle(color: colorScheme.onSurfaceVariant));
        }

        final completed = todayTasks.where((t) => t.isCompleted).length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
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
            const SizedBox(height: 6),
            ...todayTasks.take(5).map(
                  (task) => _TaskTile(task: task, ref: ref),
                ),
          ],
        );
      },
      error: (e, _) => Text('Error: $e'),
      loading: () => const LinearProgressIndicator(),
    );
  }
}

class _TaskTile extends ConsumerWidget {
  final Task task;
  final WidgetRef ref;
  const _TaskTile({required this.task, required this.ref});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            height: 22,
            width: 22,
            child: Checkbox(
              value: task.isCompleted,
              onChanged: (_) =>
                  ref.read(taskActionsProvider).toggle(task.id),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              task.title,
              style: TextStyle(
                fontSize: 13,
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

// ── Habits Content ──

class _HabitsContent extends ConsumerWidget {
  final WidgetRef ref;
  final DateTime now;

  const _HabitsContent({required this.ref, required this.now});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final habitsAsync = ref.watch(habitListProvider);

    return habitsAsync.when(
      data: (habits) {
        if (habits.isEmpty) {
          return Text('No habits yet',
              style: TextStyle(color: colorScheme.onSurfaceVariant));
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: habits
              .map((h) => _HabitTile(habit: h, now: now, ref: ref))
              .toList(),
        );
      },
      error: (e, _) => Text('Error: $e'),
      loading: () => const LinearProgressIndicator(),
    );
  }
}

class _HabitTile extends ConsumerWidget {
  final Habit habit;
  final DateTime now;
  final WidgetRef ref;

  const _HabitTile({
    required this.habit,
    required this.now,
    required this.ref,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = habit.colorValue;
    final streak = ref.watch(habitStreakProvider(habit.id));
    final isCompleted = ref.watch(habitTodayStatusProvider(habit.id));
    final logs = ref.watch(habitLogsProvider(habit.id)).valueOrNull ?? [];
    final completedDates = HabitRepository.completedDates(logs);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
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
          const SizedBox(width: 8),
          Expanded(
            child: Text(habit.name,
                style: Theme.of(context).textTheme.labelMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
          if (streak > 0)
            Container(
              margin: const EdgeInsets.only(right: 4),
              padding:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: (streak >= 7
                          ? Colors.deepOrange
                          : Colors.orange)
                      .withValues(alpha: 0.5),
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
          _WeekDots(
            completedDates: completedDates,
            color: color,
            now: now,
          ),
          const SizedBox(width: 6),
          SizedBox(
            height: 26,
            width: 68,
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
                isCompleted ? 'Done' : 'Mark',
                style: TextStyle(
                    fontSize: 11,
                    color: isCompleted ? Colors.green : null),
              ),
            ),
          ),
        ],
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

// ── Compact Week Dots ──

class _WeekDots extends StatelessWidget {
  final Set<DateTime> completedDates;
  final Color color;
  final DateTime now;

  const _WeekDots({
    required this.completedDates,
    required this.color,
    required this.now,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final weekday = now.weekday;
    final monday = now.subtract(Duration(days: weekday - 1));

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(7, (i) {
        final day = monday.add(Duration(days: i));
        final isCompleted = completedDates.contains(day);
        final isToday = day == now;
        final isPast = day.isBefore(now) || day == now;

        return Container(
          width: 14,
          height: 14,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCompleted
                ? color.withValues(alpha: 0.7)
                : isToday
                    ? colorScheme.primary.withValues(alpha: 0.3)
                    : null,
            border: isToday
                ? Border.all(
                    color: colorScheme.primary,
                    width: 1.5)
                : null,
          ),
          child: isPast && !isCompleted
              ? Center(
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colorScheme.onSurface.withValues(alpha: 0.2),
                    ),
                  ),
                )
              : null,
        );
      }),
    );
  }
}
