import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/settings/app_clock.dart';
import '../models/habit.dart';
import '../providers/habit_providers.dart';
import '../repository/habit_repository.dart';
import '../widgets/month_grid.dart';

class HabitDetailScreen extends ConsumerStatefulWidget {
  final String id;

  const HabitDetailScreen({super.key, required this.id});

  @override
  ConsumerState<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends ConsumerState<HabitDetailScreen> {
  late DateTime _viewMonth;
  late TextEditingController _nameController;
  late TextEditingController _notesController;
  int _color = 0xFF7C4DFF;
  String _icon = 'favorite';
  bool _isEditing = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    final now = ref.read(appClockNowProvider);
    _viewMonth = DateTime(now.year, now.month, 1);
    _nameController = TextEditingController();
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _initFromHabit(Habit habit) {
    if (_initialized) return;
    _nameController.text = habit.name;
    _notesController.text = habit.description ?? '';
    _color = habit.color;
    _icon = habit.icon ?? 'favorite';
    _initialized = true;
  }

  Future<void> _save() async {
    final habit = ref.read(habitProvider(widget.id)).valueOrNull;
    if (habit == null) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    await ref.read(habitActionsProvider).update(habit.copyWith(
          name: name,
          description: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
          color: _color,
          icon: _icon,
          updatedAt: DateTime.now(),
        ));
    if (mounted) setState(() => _isEditing = false);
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

  @override
  Widget build(BuildContext context) {
    final habitAsync = ref.watch(habitProvider(widget.id));
    final logsAsync = ref.watch(habitLogsProvider(widget.id));
    final streak = ref.watch(habitStreakProvider(widget.id));
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];

    return habitAsync.when(
      data: (habit) {
        if (habit == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Habit not found')),
          );
        }

        _initFromHabit(habit);
        final allLogs = logsAsync.valueOrNull ?? [];
        final now = ref.watch(appClockNowProvider);

        // Stats
        final monthLogs = allLogs
            .where((l) =>
                l.date.year == _viewMonth.year &&
                l.date.month == _viewMonth.month)
            .toList();
        final completedDates = HabitRepository.completedDates(monthLogs);
        final daysInMonth =
            DateTime(_viewMonth.year, _viewMonth.month + 1, 0).day;
        final isCurrentMonth =
            _viewMonth.year == now.year && _viewMonth.month == now.month;
        final passedDays = isCurrentMonth ? now.day : daysInMonth;
        final completionRate =
            passedDays > 0 ? (monthLogs.length / passedDays).clamp(0.0, 1.0) : 0.0;

        // This week count
        final weekday = now.weekday;
        final monday = now.subtract(Duration(days: weekday - 1));
        final todayDate = DateTime(now.year, now.month, now.day);
        final thisWeekCount = allLogs.where((l) {
          final d = DateTime(l.date.year, l.date.month, l.date.day);
          return !d.isBefore(monday) && !d.isAfter(todayDate);
        }).length;

        final color = habit.colorValue;

        return Scaffold(
          appBar: AppBar(
            title: Text(_isEditing ? l10n.editHabit : habit.name),
            actions: [
              if (_isEditing)
                IconButton(
                  icon: const Icon(Icons.save),
                  onPressed: _save,
                ),
              IconButton(
                icon: Icon(_isEditing ? Icons.close : Icons.edit_outlined),
                onPressed: () =>
                    setState(() => _isEditing = !_isEditing),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  await ref
                      .read(habitActionsProvider)
                      .delete(widget.id);
                  if (context.mounted) context.pop();
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Header
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _isEditing
                      ? _editHeader(habit, colorScheme, l10n)
                      : _viewHeader(habit, colorScheme, l10n),
                ),
              ),
              const SizedBox(height: 12),

              if (!_isEditing) ...[
                // Stats
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.statistics,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _statItem(Icons.check_circle_outline,
                                '${monthLogs.length}', l10n.thisMonth),
                            const SizedBox(width: 16),
                            _statItem(Icons.calendar_view_week,
                                '$thisWeekCount', l10n.thisWeek),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _statItem(Icons.trending_up,
                                '${(completionRate * 100).round()}%',
                                l10n.completion),
                            const SizedBox(width: 16),
                            _statItem(Icons.local_fire_department,
                                '$streak', l10n.dayStreak),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Month navigation + grid
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chevron_left),
                              onPressed: () => setState(() =>
                                  _viewMonth = DateTime(
                                      _viewMonth.year,
                                      _viewMonth.month - 1,
                                      1)),
                            ),
                            Text(
                              '${monthNames[_viewMonth.month - 1]} ${_viewMonth.year}',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall,
                            ),
                            IconButton(
                              icon: const Icon(Icons.chevron_right),
                              onPressed: () => setState(() =>
                                  _viewMonth = DateTime(
                                      _viewMonth.year,
                                      _viewMonth.month + 1,
                                      1)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        MonthGrid(
                          habitId: widget.id,
                          completedDates: completedDates,
                          color: color,
                          now: now,
                          viewMonth: _viewMonth,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Notes
                if (habit.description?.isNotEmpty ?? false)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.notes,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                      color:
                                          colorScheme.onSurfaceVariant)),
                          const SizedBox(height: 8),
                          Text(habit.description!),
                        ],
                      ),
                    ),
                  ),
                if (habit.description?.isNotEmpty ?? false)
                  const SizedBox(height: 12),

                // Archive toggle
                Card(
                  child: SwitchListTile(
                    secondary: Icon(
                        habit.isActive
                            ? Icons.archive_outlined
                            : Icons.unarchive,
                        color: colorScheme.primary),
                    title: Text(habit.isActive
                        ? l10n.archiveHabit
                        : l10n.activateHabit),
                    subtitle: Text(habit.isActive
                        ? l10n.hideFromMainList
                        : l10n.showInMainList),
                    value: !habit.isActive,
                    onChanged: (v) async {
                      await ref
                          .read(habitActionsProvider)
                          .update(habit.copyWith(
                            isActive: !habit.isActive,
                            updatedAt: DateTime.now(),
                          ));
                    },
                  ),
                ),
                const SizedBox(height: 12),

                // Log history
                Text(l10n.history,
                    style:
                        Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                ...allLogs.reversed.take(30).map(
                      (log) => ListTile(
                        dense: true,
                        leading: Icon(Icons.check_circle,
                            color: Colors.green, size: 20),
                        title: Text(
                            '${log.date.day}.${log.date.month}.${log.date.year}'),
                        trailing: Text(
                          '${log.completedAt.hour}:${log.completedAt.minute.toString().padLeft(2, '0')}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color:
                                      colorScheme.onSurfaceVariant),
                        ),
                      ),
                    ),
              ],

              if (_isEditing) ...[
                // Notes field
                TextField(
                  controller: _notesController,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: l10n.notes,
                    border: OutlineInputBorder(),
                    hintText: l10n.addNotes,
                  ),
                ),
                const SizedBox(height: 16),
                _editSettings(habit, colorScheme, l10n),
              ],
            ],
          ),
        );
      },
      error: (e, _) =>
          Scaffold(appBar: AppBar(), body: Center(child: Text('Error: $e'))),
      loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator())),
    );
  }

  Widget _viewHeader(Habit habit, ColorScheme colorScheme, AppLocalizations l10n) {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: habit.colorValue.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(_iconData(habit.icon ?? 'favorite'),
              color: habit.colorValue, size: 32),
        ),
        const SizedBox(height: 12),
        Text(habit.name,
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          switch (habit.frequencyType) {
            FrequencyType.daily => l10n.daily,
            FrequencyType.weekly => l10n.weekly,
            FrequencyType.custom => l10n.custom,
          },
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _editHeader(Habit habit, ColorScheme colorScheme, AppLocalizations l10n) {
    return Column(
      children: [
        TextField(
          controller: _nameController,
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          switch (habit.frequencyType) {
            FrequencyType.daily => l10n.daily,
            FrequencyType.weekly => l10n.weekly,
            FrequencyType.custom => l10n.custom,
          },
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _editSettings(Habit habit, ColorScheme colorScheme, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.color,
            style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            0xFF7C4DFF, 0xFFFF5252, 0xFF4CAF50, 0xFF2196F3,
            0xFFFF9800, 0xFF9C27B0, 0xFF00BCD4, 0xFF795548,
            0xFF607D8B,
          ]
              .map((c) => GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: _color == c
                            ? Border.all(
                                color: Colors.white, width: 3)
                            : null,
                        boxShadow: _color == c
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
                  ))
              .toList(),
        ),
        const SizedBox(height: 16),
        Text(l10n.icon,
            style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            'favorite', 'thumb_up', 'star', 'bolt',
            'directions_run', 'menu_book', 'water_drop',
            'bedtime', 'coffee', 'fitness_center',
            'self_improvement', 'health_and_safety',
          ]
              .map((icon) => ChoiceChip(
                    label: Icon(_iconData(icon), size: 20),
                    selected: _icon == icon,
                    onSelected: (_) =>
                        setState(() => _icon = icon),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _statItem(IconData icon, String value, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 4),
              Text(value,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
            ],
          ),
          Text(label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}
