import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/settings/app_clock.dart';
import '../../../shared/widgets/smooth_appear_animation.dart';
import '../models/habit.dart';
import '../providers/habit_providers.dart';
import '../repository/habit_repository.dart';
import '../widgets/month_grid.dart';

class HabitListScreen extends ConsumerStatefulWidget {
  const HabitListScreen({super.key});

  @override
  ConsumerState<HabitListScreen> createState() => _HabitListScreenState();
}

class _HabitListScreenState extends ConsumerState<HabitListScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final habitsAsync = ref.watch(habitListProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final now = ref.watch(appClockNowProvider);

    return Scaffold(
      appBar: AppBar(
        title: SmoothAppearAnimation(
          delayMs: 50,
          slideY: -8,
          child: Text(l10n.habits),
        ),
      ),
      body: SmoothAppearAnimation(
        delayMs: 120,
        slideY: 20,
        child: habitsAsync.when(
        data: (habits) {
          if (habits.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.self_improvement,
                      size: 64,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4)),
                  const SizedBox(height: 16),
                  Text(l10n.noHabitsYet,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 8),
                  Text(l10n.createFirstHabitHint,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant
                              .withValues(alpha: 0.6))),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            itemCount: habits.length,
            itemBuilder: (_, index) {
              final habit = habits[index];
              final completedDates = ref
                  .watch(habitLogsProvider(habit.id))
                  .valueOrNull;
              final streak = ref.watch(habitStreakProvider(habit.id));
              return RepaintBoundary(
                key: ValueKey(habit.id),
                child: _HabitTile(
                  habit: habit,
                  streak: streak,
                  now: now,
                  completedDates: HabitRepository.completedDates(
                      completedDates ?? []),
                ),
              );
            },
          );
        },
        error: (e, _) => Center(child: Text('Error: $e')),
        loading: () => const Center(child: CircularProgressIndicator()),
      ),
      ),
      floatingActionButton: SmoothAppearAnimation(
        delayMs: 240,
        slideY: 24,
        child: FloatingActionButton.extended(
          heroTag: 'add_habit',
          onPressed: () => _showCreateSheet(context, l10n),
          icon: const Icon(Icons.add),
          label: Text(l10n.newHabit),
        ),
      ),
    );
  }

  void _showCreateSheet(BuildContext context, AppLocalizations l10n) {
    final nameController = TextEditingController();
    var selectedColor = 0xFF7C4DFF;
    var selectedIcon = 'favorite';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.newHabit,
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      decoration: InputDecoration(
                        labelText: l10n.habitName,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(l10n.color, style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        0xFF7C4DFF, 0xFFFF5252, 0xFF4CAF50, 0xFF2196F3,
                        0xFFFF9800, 0xFF9C27B0, 0xFF00BCD4, 0xFF795548,
                        0xFF607D8B,
                      ]
                          .map((c) => GestureDetector(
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
                                              color:
                                                  Color(c).withValues(alpha: 0.5),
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
                    Text(l10n.icon, style: Theme.of(context).textTheme.labelLarge),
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
                                selected: selectedIcon == icon,
                                onSelected: (_) =>
                                    setSheetState(() => selectedIcon = icon),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () async {
                        final name = nameController.text.trim();
                        if (name.isEmpty) return;
                        await ref.read(habitActionsProvider).create(
                              name: name,
                              color: selectedColor,
                              icon: selectedIcon,
                            );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                      ),
                      child: Text(l10n.createHabit),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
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

class _HabitTile extends ConsumerWidget {
  final Habit habit;
  final int streak;
  final DateTime now;
  final Set<DateTime> completedDates;

  const _HabitTile({
    required this.habit,
    required this.streak,
    required this.now,
    required this.completedDates,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final color = habit.colorValue;
    final isCompleted = ref.watch(habitTodayStatusProvider(habit.id));

    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/habits/${habit.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(_iconData(habit.icon ?? 'favorite'),
                        color: color, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(habit.name,
                        style: Theme.of(context).textTheme.titleSmall),
                  ),
                  if (streak > 0)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.local_fire_department,
                              size: 16,
                              color: streak >= 7
                                  ? Colors.deepOrange
                                  : Colors.orange),
                          const SizedBox(width: 2),
                          Text('$streak',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: streak >= 7
                                      ? Colors.deepOrange
                                      : Colors.orange)),
                        ],
                      ),
                    ),
                  if (isCompleted)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(l10n.done,
                          style: TextStyle(
                              color: Colors.green,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ),
                  const Icon(Icons.chevron_right, size: 20),
                ],
              ),
              const SizedBox(height: 10),
              MonthGrid(
                habitId: habit.id,
                completedDates: completedDates,
                color: color,
                now: now,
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
