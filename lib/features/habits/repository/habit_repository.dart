import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../models/habit.dart';

const _uuid = Uuid();

class HabitRepository {
  final AppDatabase _db;

  HabitRepository(this._db);

  Stream<List<Habit>> watchAll() => _db.watchAllHabits();

  Stream<Habit?> watchById(String id) => _db.watchHabitById(id);

  Stream<List<HabitLog>> watchLogs(String habitId) =>
      _db.watchHabitLogs(habitId);

  Future<void> create({
    required String name,
    String? description,
    FrequencyType frequencyType = FrequencyType.daily,
    int color = 0xFF7C4DFF,
    String? icon,
  }) async {
    final now = DateTime.now();
    final habit = Habit(
      id: _uuid.v4(),
      name: name,
      description: description,
      frequencyType: frequencyType,
      color: color,
      icon: icon,
      createdAt: now,
      updatedAt: now,
    );
    await _db.insertHabit(habit);
  }

  Future<void> update(Habit habit) => _db.updateHabit(habit);

  Future<void> delete(String id) => _db.deleteHabit(id);

  Future<bool> isCompletedToday(String habitId) async {
    final log = await _db.findTodayLog(habitId);
    return log != null;
  }

  Future<void> toggleToday(String habitId) async {
    final existing = await _db.findTodayLog(habitId);
    if (existing != null) {
      await _db.deleteHabitLog(existing.id);
    } else {
      final now = DateTime.now();
      final log = HabitLog(
        id: _uuid.v4(),
        habitId: habitId,
        date: DateTime(now.year, now.month, now.day),
        completedAt: now,
      );
      await _db.insertHabitLog(log);
    }
  }

  Future<void> toggleDate(String habitId, DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);
    final existing = await _db.findLogByDate(habitId, normalized);
    if (existing != null) {
      await _db.deleteHabitLog(existing.id);
    } else {
      final now = DateTime.now();
      final log = HabitLog(
        id: _uuid.v4(),
        habitId: habitId,
        date: normalized,
        completedAt: now,
      );
      await _db.insertHabitLog(log);
    }
  }

  static int calculateStreak(List<HabitLog> logs, {DateTime? now}) {
    if (logs.isEmpty) return 0;

    final today = now ?? DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    final logDates = logs
        .map((l) {
          final local = l.date.toLocal();
          return DateTime(local.year, local.month, local.day);
        })
        .toSet();

    var checkDate = todayDate;
    var streak = 0;

    if (logDates.contains(todayDate)) {
      while (logDates.contains(checkDate)) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      }
    } else {
      checkDate = todayDate.subtract(const Duration(days: 1));
      while (logDates.contains(checkDate)) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      }
    }

    return streak;
  }

  static Set<DateTime> completedDates(List<HabitLog> logs) {
    return logs
        .map((l) {
          final local = l.date.toLocal();
          return DateTime(local.year, local.month, local.day);
        })
        .toSet();
  }

  static Set<DateTime> lastNDays(int n, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    return {
      for (var i = 0; i < n; i++)
        todayDate.subtract(Duration(days: i)),
    };
  }
}
