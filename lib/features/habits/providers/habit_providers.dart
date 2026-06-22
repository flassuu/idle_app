import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/settings/app_clock.dart';
import '../models/habit.dart';
import '../repository/habit_repository.dart';

final habitRepositoryProvider = Provider<HabitRepository>((ref) {
  return HabitRepository(ref.watch(appDatabaseProvider));
});

final habitListProvider = StreamProvider<List<Habit>>((ref) {
  return ref.watch(habitRepositoryProvider).watchAll();
});

final habitProvider = StreamProvider.family<Habit?, String>((ref, id) {
  return ref.watch(habitRepositoryProvider).watchById(id);
});

final habitLogsProvider =
    StreamProvider.family<List<HabitLog>, String>((ref, habitId) {
  return ref.watch(habitRepositoryProvider).watchLogs(habitId);
});

final habitActionsProvider = Provider<HabitRepository>((ref) {
  return ref.watch(habitRepositoryProvider);
});

final habitStreakProvider = Provider.family<int, String>((ref, habitId) {
  final logs = ref.watch(habitLogsProvider(habitId)).valueOrNull ?? [];
  final now = ref.watch(appClockNowProvider);
  return HabitRepository.calculateStreak(logs, now: now);
});

final habitTodayStatusProvider = Provider.family<bool, String>((ref, habitId) {
  final logs = ref.watch(habitLogsProvider(habitId)).valueOrNull ?? [];
  final now = ref.watch(appClockNowProvider);
  final todayDate = DateTime(now.year, now.month, now.day);
  return logs.any((l) {
    final local = l.date.toLocal();
    return local.year == todayDate.year &&
        local.month == todayDate.month &&
        local.day == todayDate.day;
  });
});

final habitToggleTodayProvider = Provider<Future<void> Function(String)>((ref) {
  final repo = ref.watch(habitRepositoryProvider);
  final now = ref.watch(appClockNowProvider);
  return (habitId) => repo.toggleDate(habitId, now);
});
