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

// ── custom scroll behavior: allow overscroll on Android ──

class _BouncingBehavior extends ScrollBehavior {
  const _BouncingBehavior();
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics();
}

// ── Dashboard ──

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _isAddRevealed = false;
  static const _revealThreshold = 60.0;

  bool _onScrollNotification(ScrollNotification n) {
    if (n is ScrollUpdateNotification) {
      final overscroll = n.metrics.pixels - n.metrics.maxScrollExtent;
      if (overscroll > _revealThreshold && !_isAddRevealed) {
        HapticFeedback.lightImpact();
        setState(() => _isAddRevealed = true);
      } else if (overscroll <= 0 && _isAddRevealed) {
        setState(() => _isAddRevealed = false);
      }
    }
    return false;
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
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          dismissDirection: DismissDirection.horizontal,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () =>
                ref.read(dashboardSectionsProvider.notifier).add(section),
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
          : Stack(
              children: [
                RefreshIndicator(
                  onRefresh: _onRefresh,
                  child: NotificationListener<ScrollNotification>(
                  onNotification: _onScrollNotification,
                  child: ScrollConfiguration(
                    behavior: const _BouncingBehavior(),
                    child: ReorderableListView.builder(
                        physics:
                            const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                        itemCount: sections.length,
                        buildDefaultDragHandles: true,
                        onReorderItem: (oldIndex, newIndex) {
                          ref
                              .read(dashboardSectionsProvider.notifier)
                              .reorder(oldIndex, newIndex);
                        },
                        proxyDecorator: (child, _, _) => Transform(
                          transform:
                              Matrix4.diagonal3Values(1.05, 1.05, 1.0)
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
                            onSettings: () =>
                                _showTileSettings(section),
                            child: _TileCard(
                              section: section,
                              now: now,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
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
    );
  }

  void _showTileSettings(DashboardSection section) {
    final colorScheme = Theme.of(context).colorScheme;
    final configs = ref.read(tileConfigProvider);
    final config = configs[section] ?? const TileConfig();
    int? selectedColor = config.color;
    double selectedHeight = config.height;
    bool selectedAutoHeight = config.autoHeight;
    double selectedScale = config.scale;
    HabitViewMode selectedHabitMode = config.habitViewMode;

    showModalBottomSheet(
      context: context,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: SingleChildScrollView(
              child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(section.icon,
                        size: 28, color: colorScheme.primary),
                    const SizedBox(width: 12),
                    Text(_tileTitle(section),
                        style: Theme.of(context).textTheme.titleLarge),
                  ],
                ),
                const SizedBox(height: 20),
                // Color tint
                Text('Color tint',
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    GestureDetector(
                      onTap: () =>
                          setSheetState(() => selectedColor = null),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: colorScheme.outline),
                          color: selectedColor == null
                              ? colorScheme.primaryContainer
                              : null,
                        ),
                        child: selectedColor == null
                            ? Icon(Icons.close,
                                size: 16,
                                color: colorScheme.onPrimaryContainer)
                            : null,
                      ),
                    ),
                    ..._tileColors.map((c) => GestureDetector(
                      onTap: () =>
                          setSheetState(() => selectedColor = c),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: selectedColor == c
                              ? Border.all(
                                  color: Colors.white, width: 3)
                              : null,
                          boxShadow: selectedColor == c
                              ? [
                                  BoxShadow(
                                    color: Color(c)
                                        .withValues(alpha: 0.5),
                                    blurRadius: 8,
                                  )
                                ]
                              : null,
                        ),
                      ),
                    )),
                  ],
                ),
                const SizedBox(height: 20),
                // Auto height checkbox + slider
                Row(
                  children: [
                    Checkbox(
                      value: selectedAutoHeight,
                      onChanged: (v) => setSheetState(
                          () => selectedAutoHeight = v ?? true),
                    ),
                    const SizedBox(width: 8),
                    Text('Auto height',
                        style: Theme.of(context).textTheme.labelLarge),
                  ],
                ),
                if (!selectedAutoHeight) ...[
                  const SizedBox(height: 4),
                  Text('Height: ${selectedHeight.round()} px',
                      style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 4),
                  Slider(
                    value: selectedHeight,
                    min: 100,
                    max: 600,
                    divisions: 10,
                    label: '${selectedHeight.round()} px',
                    onChanged: (v) =>
                        setSheetState(() => selectedHeight = v),
                  ),
                ],
                const SizedBox(height: 16),
                // Scale
                Text('Scale: ${selectedScale.toStringAsFixed(1)}×',
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 4),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('1×'),
                        Expanded(
                          child: Slider(
                            value: selectedScale,
                            min: 1.0,
                            max: 2.0,
                            divisions: 1,
                            onChanged: (v) => setSheetState(
                                () => selectedScale = v),
                          ),
                        ),
                        const Text('2×'),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 24),
                      child: Text(
                        selectedScale == 1.0
                            ? 'Compact: all in one row'
                            : 'Large: multi-row layout',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(
                                color: colorScheme
                                    .onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
                // Habit view mode (only for habits tile)
                if (section == DashboardSection.habits) ...[
                  const SizedBox(height: 16),
                  Text('Habit view',
                      style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 8),
                  SegmentedButton<HabitViewMode>(
                    segments: const [
                      ButtonSegment(
                          value: HabitViewMode.row, label: Text('Row')),
                      ButtonSegment(
                          value: HabitViewMode.tile,
                          label: Text('Tile')),
                    ],
                    selected: {selectedHabitMode},
                    onSelectionChanged: (v) =>
                        setSheetState(() => selectedHabitMode = v.first),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      final notifier =
                          ref.read(tileConfigProvider.notifier);
                      notifier.setColor(section, selectedColor);
                      notifier.setHeight(section, selectedHeight);
                      notifier.setAutoHeight(
                          section, selectedAutoHeight);
                      notifier.setScale(section, selectedScale);
                      if (section == DashboardSection.habits) {
                        notifier.setHabitViewMode(
                            section, selectedHabitMode);
                      }
                      Navigator.pop(ctx);
                    },
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ),
          ),
        ),
      ),
    );
  }

  static const _tileColors = [
    0xFF7C4DFF,
    0xFFFF5252,
    0xFF4CAF50,
    0xFF2196F3,
    0xFFFF9800,
    0xFF9C27B0,
    0xFF00BCD4,
    0xFF795548,
    0xFF607D8B,
  ];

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

// ── Swipeable Tile ──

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

class _SwipeableTileState extends State<_SwipeableTile> {
  double _dragX = 0.0;
  bool _hapticsTriggered = false;
  static const _dismissFraction = 0.22;

  void _onHorizontalDragUpdate(DragUpdateDetails d) {
    _dragX += d.delta.dx;
    setState(() {});

    final width = context.size?.width ?? 400;
    final reached = _dragX.abs() > width * _dismissFraction;
    if (reached && !_hapticsTriggered) {
      HapticFeedback.mediumImpact();
      _hapticsTriggered = true;
    } else if (!reached && _hapticsTriggered) {
      HapticFeedback.mediumImpact();
      _hapticsTriggered = false;
    }
  }

  void _onHorizontalDragEnd(DragEndDetails d) {
    final width = context.size?.width ?? 400;
    _hapticsTriggered = false;
    if (_dragX.abs() > width * _dismissFraction) {
      if (_dragX < 0) {
        widget.onDelete();
      } else {
        widget.onSettings();
      }
    }
    _dragX = 0.0;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: GestureDetector(
          onHorizontalDragUpdate: _onHorizontalDragUpdate,
          onHorizontalDragEnd: _onHorizontalDragEnd,
          child: Stack(
            children: [
              if (_dragX < 0)
                Positioned.fill(
                  child: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    color: colorScheme.errorContainer,
                    child: Icon(Icons.delete_outline,
                        color: colorScheme.error),
                  ),
                ),
              if (_dragX > 0)
                Positioned.fill(
                  child: Container(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 20),
                    color: colorScheme.primaryContainer,
                    child: Icon(Icons.settings_outlined,
                        color: colorScheme.primary),
                  ),
                ),
              Transform(
                transform:
                    Matrix4.translationValues(_dragX, 0, 0),
                child: widget.child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Tile Card ──

class _TileCard extends ConsumerWidget {
  final DashboardSection section;
  final DateTime now;

  const _TileCard({
    required this.section,
    required this.now,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final configs = ref.watch(tileConfigProvider);
    final config = configs[section] ?? const TileConfig();
    final tintColor = config.color != null
        ? Color(config.color!).withValues(alpha: 0.08)
        : null;
    final height = config.autoHeight ? null : config.height;
    final scale = config.scale;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: tintColor != null ? Clip.antiAlias : Clip.none,
      child: Container(
        constraints: height != null
            ? BoxConstraints(minHeight: height)
            : null,
        decoration: tintColor != null
            ? BoxDecoration(color: tintColor)
            : null,
        child: Padding(
          padding: EdgeInsets.all(12 * scale),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(section.icon,
                      size: 18,
                      color: colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(_title(),
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall),
                ],
              ),
              SizedBox(height: 8),
              _buildContent(context, ref, config),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
      BuildContext context, WidgetRef ref, TileConfig config) {
    return switch (section) {
      DashboardSection.tasks => _TasksContent(now: now),
      DashboardSection.habits =>
        _HabitsContent(now: now, config: config),
      _ => _PlaceholderContent(section: section),
    };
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
  final DateTime now;

  const _TasksContent({required this.now});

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
  final DateTime now;
  final TileConfig config;

  const _HabitsContent({required this.now, required this.config});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final habitsAsync = ref.watch(habitListProvider);

    return habitsAsync.when(
      data: (habits) {
        if (habits.isEmpty) {
          return Text('No habits yet',
              style:
                  TextStyle(color: colorScheme.onSurfaceVariant));
        }
        if (config.habitViewMode == HabitViewMode.tile) {
          final width =
              (MediaQuery.of(context).size.width - (16 + 24 + 12)) /
                  2;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: habits
                .map((h) => SizedBox(
                      width: width,
                      child: _TileModeHabit(
                          habit: h, now: now, config: config),
                    ))
                .toList(),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: habits
              .map((h) => _RowModeHabit(
                  habit: h, now: now, config: config))
              .toList(),
        );
      },
      error: (e, _) => Text('Error: $e'),
      loading: () => const LinearProgressIndicator(),
    );
  }
}

class _RowModeHabit extends ConsumerWidget {
  final Habit habit;
  final DateTime now;
  final TileConfig config;

  const _RowModeHabit({
    required this.habit,
    required this.now,
    required this.config,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = habit.colorValue;
    final streak = ref.watch(habitStreakProvider(habit.id));
    final todayDone = ref.watch(habitTodayStatusProvider(habit.id));
    final logs =
        ref.watch(habitLogsProvider(habit.id)).valueOrNull ?? [];
    final completedDates = HabitRepository.completedDates(logs);
    final scale = config.scale;
    final weekStart = ref.watch(weekStartProvider);

    return Padding(
      padding: EdgeInsets.only(bottom: 6 * scale),
      child: GestureDetector(
        onTap: () => context.push('/habits/${habit.id}'),
        child: scale <= 1.5
            ? Row(
                children: [
                  Container(
                    width: 28 * scale,
                    height: 28 * scale,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(_habitIcon(habit.icon ?? 'favorite'),
                        color: color, size: 16 * scale),
                  ),
                  SizedBox(width: 8 * scale),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 150 * scale),
                    child: Text(habit.name,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontSize: 15 * scale),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                  SizedBox(width: 6 * scale),
                  _StreakBadge(
                      streak: streak,
                      todayDone: todayDone,
                      scale: scale),
                  SizedBox(width: 6 * scale),
                  _WeekSquares(
                    completedDates: completedDates,
                    color: color,
                    now: now,
                    habitId: habit.id,
                    scale: scale,
                    weekStart: weekStart,
                  ),
                  SizedBox(width: 6 * scale),
                  _MarkButton(habitId: habit.id, scale: scale),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28 * scale,
                        height: 28 * scale,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(
                            _habitIcon(habit.icon ?? 'favorite'),
                            color: color,
                            size: 16 * scale),
                      ),
                      SizedBox(width: 8 * scale),
                      Expanded(
                        child: Text(habit.name,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontSize: 15 * scale),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      SizedBox(width: 6 * scale),
                      _StreakBadge(
                          streak: streak,
                          todayDone: todayDone,
                          scale: scale),
                    ],
                  ),
                  SizedBox(height: 6 * scale),
                  Center(
                    child: _WeekSquares(
                      completedDates: completedDates,
                      color: color,
                      now: now,
                      habitId: habit.id,
                      scale: scale,
                      weekStart: weekStart,
                    ),
                  ),
                  SizedBox(height: 6 * scale),
                  Row(
                    children: [
                      const Expanded(child: SizedBox()),
                      _MarkButton(habitId: habit.id, scale: scale),
                      const Expanded(child: SizedBox()),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

class _TileModeHabit extends ConsumerWidget {
  final Habit habit;
  final DateTime now;
  final TileConfig config;

  const _TileModeHabit({
    required this.habit,
    required this.now,
    required this.config,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = habit.colorValue;
    final streak = ref.watch(habitStreakProvider(habit.id));
    final todayDone = ref.watch(habitTodayStatusProvider(habit.id));
    final logs =
        ref.watch(habitLogsProvider(habit.id)).valueOrNull ?? [];
    final completedDates = HabitRepository.completedDates(logs);
    final scale = config.scale;
    final weekStart = ref.watch(weekStartProvider);

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/habits/${habit.id}'),
        child: Padding(
          padding: EdgeInsets.all(8 * scale),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 24 * scale,
                    height: 24 * scale,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(_habitIcon(habit.icon ?? 'favorite'),
                        color: color, size: 14 * scale),
                  ),
                  SizedBox(width: 6 * scale),
                  Expanded(
                    child: Text(habit.name,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontSize: 14 * scale),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                  SizedBox(width: 2),
                  _StreakBadge(
                      streak: streak,
                      todayDone: todayDone,
                      scale: scale * 0.85),
                ],
              ),
              SizedBox(height: 8 * scale),
              _WeekSquares(
                completedDates: completedDates,
                color: color,
                now: now,
                habitId: habit.id,
                scale: scale * 0.9,
                weekStart: weekStart,
              ),
              SizedBox(height: 6 * scale),
              _MarkButton(habitId: habit.id, scale: scale),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Week Squares (7-day heatmap) ──

class _WeekSquares extends ConsumerWidget {
  final Set<DateTime> completedDates;
  final Color color;
  final DateTime now;
  final String habitId;
  final double scale;
  final WeekStart weekStart;

  const _WeekSquares({
    required this.completedDates,
    required this.color,
    required this.now,
    required this.habitId,
    this.scale = 1.0,
    this.weekStart = WeekStart.monday,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final nowDate = DateTime(now.year, now.month, now.day);
    final weekday = nowDate.weekday;
    final firstDayOffset =
        weekStart == WeekStart.monday ? 1 : 7;
    final firstDay = nowDate
        .subtract(Duration(days: (weekday - firstDayOffset) % 7));
    final sqSize = 18 * scale;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(7, (i) {
        final day = firstDay.add(Duration(days: i));
        final isCompleted = completedDates.contains(day);
        final isToday = day == nowDate;
        final isPast = day.isBefore(nowDate) || isToday;

        return GestureDetector(
          onTap: isPast
              ? () => ref
                  .read(habitActionsProvider)
                  .toggleDate(habitId, day)
              : null,
          child: Container(
            width: sqSize,
            height: sqSize,
            margin: EdgeInsets.symmetric(horizontal: 1.5 * scale),
            decoration: BoxDecoration(
              color: isCompleted
                  ? color.withValues(alpha: 0.7)
                  : null,
              borderRadius: BorderRadius.circular(3),
              border: Border.all(
                color: isCompleted
                    ? color
                    : isToday
                        ? colorScheme.primary
                        : isPast
                            ? colorScheme.outline
                                .withValues(alpha: 0.3)
                            : colorScheme.outline
                                .withValues(alpha: 0.12),
                width: isToday ? 2 : 1,
              ),
            ),
          ),
        );
      }),
    );
  }
}

// ── Mark Button ──

class _MarkButton extends ConsumerWidget {
  final String habitId;
  final double scale;

  const _MarkButton({required this.habitId, this.scale = 1.0});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCompleted =
        ref.watch(habitTodayStatusProvider(habitId));
    return SizedBox(
      height: 28 * scale,
      child: FilledButton.tonal(
        onPressed: () =>
            ref.read(habitToggleTodayProvider)(habitId),
        style: FilledButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: isCompleted
              ? Colors.green.withValues(alpha: 0.15)
              : null,
        ),
        child: Text(
          isCompleted ? 'Done' : 'Mark',
          style: TextStyle(
              fontSize: 14 * scale,
              color: isCompleted ? Colors.green : null),
        ),
      ),
    );
  }
}

// ── Streak Badge ──

class _StreakBadge extends StatefulWidget {
  final int streak;
  final bool todayDone;
  final double scale;

  const _StreakBadge({
    required this.streak,
    required this.todayDone,
    this.scale = 1.0,
  });

  @override
  State<_StreakBadge> createState() => _StreakBadgeState();
}

class _StreakBadgeState extends State<_StreakBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  bool _overflow = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );
    _overflow = '${widget.streak}'.length > 2;
    if (_overflow) _anim.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_StreakBadge old) {
    super.didUpdateWidget(old);
    if (old.streak != widget.streak || old.scale != widget.scale) {
      _overflow = '${widget.streak}'.length > 2;
      if (_overflow) {
        _anim.repeat(reverse: true);
      } else {
        _anim.stop();
        _anim.value = 0;
      }
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final streakActive = widget.todayDone && widget.streak > 0;
    final streakColor = streakActive
        ? (widget.streak >= 7 ? Colors.deepOrange : Colors.orange)
        : Colors.grey;

    final fontSize = 12 * widget.scale;
    final textStyle = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      color: streakColor,
    );

    final textStr = '${widget.streak}';
    final digits = textStr.length;

    return Container(
      width: 30 * widget.scale + 14,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: streakColor.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(Icons.local_fire_department,
              size: 14 * widget.scale, color: streakColor),
          const SizedBox(width: 2),
          Expanded(
            child: ClipRect(
              child: digits > 2
                  ? _AutoScrollText(
                      text: textStr,
                      style: textStyle,
                      anim: _anim,
                    )
                  : Text(
                      textStr,
                      style: textStyle,
                      textAlign: TextAlign.right,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AutoScrollText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final Animation<double> anim;

  const _AutoScrollText({
    required this.text,
    required this.style,
    required this.anim,
  });

  @override
  State<_AutoScrollText> createState() => _AutoScrollTextState();
}

class _AutoScrollTextState extends State<_AutoScrollText> {
  final _key = GlobalKey();
  double _textWidth = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void didUpdateWidget(_AutoScrollText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _measure() {
    final renderBox = _key.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null) _textWidth = renderBox.size.width;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scroll = (_textWidth - constraints.maxWidth + 8).clamp(0.0, double.infinity);
        return Transform.translate(
          offset: Offset(-widget.anim.value * scroll, 0),
          child: Text(widget.text, style: widget.style, key: _key),
        );
      },
    );
  }
}

IconData _habitIcon(String name) {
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
