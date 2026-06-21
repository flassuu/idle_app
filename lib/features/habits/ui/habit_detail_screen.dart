import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/habit.dart';
import '../providers/habit_providers.dart';
import '../repository/habit_repository.dart';
import '../widgets/habit_heatmap.dart';

class HabitDetailScreen extends ConsumerStatefulWidget {
  final String id;

  const HabitDetailScreen({super.key, required this.id});

  @override
  ConsumerState<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends ConsumerState<HabitDetailScreen> {
  late TextEditingController _nameController;
  late TextEditingController _descController;
  int _color = 0xFF7C4DFF;
  String _icon = 'favorite';
  bool _isEditing = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _descController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _initFromHabit(Habit habit) {
    if (_initialized) return;
    _nameController.text = habit.name;
    _descController.text = habit.description ?? '';
    _color = habit.color;
    _icon = habit.icon ?? 'favorite';
    _initialized = true;
  }

  Future<void> _save() async {
    final habitAsync = ref.read(habitProvider(widget.id));
    final habit = habitAsync.valueOrNull;
    if (habit == null) return;

    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    await ref.read(habitActionsProvider).update(habit.copyWith(
          name: name,
          description: _descController.text.trim().isEmpty
              ? null
              : _descController.text.trim(),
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

    return habitAsync.when(
      data: (habit) {
        if (habit == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Habit not found')),
          );
        }

        _initFromHabit(habit);

        return Scaffold(
          appBar: AppBar(
            title: Text(habit.name),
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
                  await ref.read(habitActionsProvider).delete(widget.id);
                  if (context.mounted) context.pop();
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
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
                      if (_isEditing)
                        TextField(
                          controller: _nameController,
                          style: Theme.of(context).textTheme.titleLarge,
                          textAlign: TextAlign.center,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        )
                      else
                        Text(habit.name,
                            style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 4),
                      Text(
                        switch (habit.frequencyType) {
                          FrequencyType.daily => 'Daily',
                          FrequencyType.weekly => 'Weekly',
                          FrequencyType.custom => 'Custom',
                        },
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Streak + Heatmap
              if (!_isEditing && streak > 0)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.local_fire_department,
                              size: 20,
                              color: streak >= 7
                                  ? Colors.deepOrange
                                  : Colors.orange,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '$streak-day streak',
                              style:
                                  Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        HabitHeatmap(
                          completedDates:
                              HabitRepository.completedDates(
                                  logsAsync.valueOrNull ?? []),
                          habitColor: habit.colorValue,
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),

              // Description
              if (_isEditing) ...[
                TextField(
                  controller: _descController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(),
                    hintText: 'Add description...',
                  ),
                ),
                const SizedBox(height: 16),
                Text('Color', style: Theme.of(context).textTheme.labelLarge),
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
                                    ? Border.all(color: Colors.white, width: 3)
                                    : null,
                                boxShadow: _color == c
                                    ? [
                                        BoxShadow(
                                          color: Color(c).withValues(alpha: 0.5),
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
                Text('Icon', style: Theme.of(context).textTheme.labelLarge),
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

              if (!_isEditing && (habit.description?.isNotEmpty ?? false)) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Description',
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant)),
                        const SizedBox(height: 8),
                        Text(habit.description!),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 24),
              Text('History', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              logsAsync.when(
                data: (logs) {
                  if (logs.isEmpty) {
                    return Text('No entries yet',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant));
                  }
                  return Column(
                    children: logs.take(30).map((log) {
                      return ListTile(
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
                                ?.copyWith(color: colorScheme.onSurfaceVariant)),
                      );
                    }).toList(),
                  );
                },
                error: (e, _) => Text('Error: $e'),
                loading: () => const LinearProgressIndicator(),
              ),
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
}
