import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/settings/app_clock.dart';
import '../models/task.dart';
import '../models/category.dart';
import '../repository/task_repository.dart';

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepository(ref.watch(appDatabaseProvider));
});

// ── Task list ──

final taskListProvider = StreamProvider<List<Task>>((ref) {
  return ref.watch(taskRepositoryProvider).watchAll();
});

final todayTasksProvider = StreamProvider<List<Task>>((ref) {
  final now = ref.watch(appClockNowProvider);
  final today = DateTime(now.year, now.month, now.day);
  return ref.watch(taskRepositoryProvider).watchByDate(today);
});

final taskProvider = StreamProvider.family<Task?, String>((ref, id) {
  return ref.watch(taskRepositoryProvider).watchById(id);
});

// ── Subtasks ──

final subTaskListProvider =
    StreamProvider.family<List<dynamic>, String>((ref, taskId) {
  return ref.watch(taskRepositoryProvider).watchSubTasks(taskId);
});

// ── Categories ──

final categoryListProvider = StreamProvider<List<TaskCategory>>((ref) {
  return ref.watch(taskRepositoryProvider).watchCategories();
});

// ── Actions ──

final taskActionsProvider = Provider<TaskRepository>((ref) {
  return ref.watch(taskRepositoryProvider);
});
