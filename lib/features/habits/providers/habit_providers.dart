import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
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
  return HabitRepository.calculateStreak(logs);
});

final habitTodayStatusProvider = Provider.family<bool, String>((ref, habitId) {
  final logs = ref.watch(habitLogsProvider(habitId)).valueOrNull ?? [];
  final today = DateTime.now();
  final todayDate = DateTime(today.year, today.month, today.day);
  return logs.any((l) =>
      l.date.year == todayDate.year &&
      l.date.month == todayDate.month &&
      l.date.day == todayDate.day);
});
