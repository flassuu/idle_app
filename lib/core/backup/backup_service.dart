import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../providers/app_version.dart';
import 'backup_schema.dart';

class BackupService {
  final AppDatabase _db;

  BackupService(this._db);

  // ── Export ──

  Future<String> exportBackupToString() async {
    final version = await getAppVersion();
    final data = await _gatherAllData();
    final backup = {
      'schemaVersion': currentSchemaVersion,
      'appVersion': version,
      'exportedAt': DateTime.now().toIso8601String(),
      'data': data,
    };
    return jsonEncode(backup);
  }

  Future<void> exportBackup(String filePath) async {
    final json = await exportBackupToString();
    await File(filePath).writeAsString(json);
  }

  Future<Map<String, List<Map<String, dynamic>>>> _gatherAllData() async {
    return {
      'categories': (await _db.getAllCategories()).map((e) => e.toJson()).toList(),
      'tasks': (await _db.getAllTasks()).map((e) => e.toJson()).toList(),
      'subTasks': (await _db.getAllSubTasks()).map((e) => e.toJson()).toList(),
      'habits': (await _db.getAllHabits()).map((e) => e.toJson()).toList(),
      'habitLogs': (await _db.getAllHabitLogs()).map((e) => e.toJson()).toList(),
      'badHabits': (await _db.getAllBadHabits()).map((e) => e.toJson()).toList(),
      'badHabitLogs':
          (await _db.getAllBadHabitLogs()).map((e) => e.toJson()).toList(),
      'projects': (await _db.getAllProjects()).map((e) => e.toJson()).toList(),
      'projectSubTasks':
          (await _db.getAllProjectSubTasks()).map((e) => e.toJson()).toList(),
      'pomodoroSessions':
          (await _db.getAllPomodoroSessions()).map((e) => e.toJson()).toList(),
    };
  }

  // ── Preview ──

  Future<BackupPreview?> readPreview(String filePath) async {
    try {
      final json = await File(filePath).readAsString();
      return BackupPreview.fromJsonFile(json);
    } catch (_) {
      return null;
    }
  }

  // ── Import ──

  Future<void> importBackup(String filePath, Set<String> sections) async {
    final json = await File(filePath).readAsString();
    final map = jsonDecode(json) as Map<String, dynamic>;
    final schemaVersion = map['schemaVersion'] as int? ?? 0;

    if (schemaVersion > currentSchemaVersion) {
      throw BackupTooNewException(
        'Backup schema v$schemaVersion > app schema v$currentSchemaVersion',
      );
    }

    final data = map['data'] as Map<String, dynamic>? ?? {};

    // Delete in FK-safe order (children first)
    if (sections.contains('pomodoroSessions')) {
      await _db.deleteAllPomodoroSessions();
    }
    if (sections.contains('habitLogs')) {
      await _db.deleteAllHabitLogs();
    }
    if (sections.contains('badHabitLogs')) {
      await _db.deleteAllBadHabitLogs();
    }
    if (sections.contains('subTasks')) {
      await _db.deleteAllSubTasks();
    }
    if (sections.contains('tasks')) {
      await _db.deleteAllTasks();
    }
    if (sections.contains('projectSubTasks')) {
      await _db.deleteAllProjectSubTasks();
    }
    if (sections.contains('projects')) {
      await _db.deleteAllProjects();
    }
    if (sections.contains('categories')) {
      await _db.deleteAllCategories();
    }
    if (sections.contains('habits')) {
      await _db.deleteAllHabits();
    }
    if (sections.contains('badHabits')) {
      await _db.deleteAllBadHabits();
    }

    // Reset auto-increment sequences
    // (Not needed — all IDs are UUID strings, no AUTOINCREMENT)

    // Insert in FK-safe order (parents first)
    await _db.batch((batch) {
      // ── Parents (no FK dependencies) ──
      if (sections.contains('categories')) {
        final items = data['categories'] as List<dynamic>? ?? [];
        for (final item in items) {
          batch.insert(
            _db.categories,
            CategoriesCompanion(
              id: Value(item['id'] as String),
              name: Value(item['name'] as String),
              color: Value(item['color'] as int),
              icon: Value(item['icon'] as String?),
              sortOrder: Value(item['sortOrder'] as int? ?? 0),
            ),
          );
        }
      }

      if (sections.contains('habits')) {
        final items = data['habits'] as List<dynamic>? ?? [];
        for (final item in items) {
          batch.insert(
            _db.habits,
            HabitsCompanion(
              id: Value(item['id'] as String),
              name: Value(item['name'] as String),
              description: Value(item['description'] as String?),
              frequencyType: Value(item['frequencyType'] as int? ?? 0),
              frequencyDays: Value(item['frequencyDays'] as String?),
              weeklyFrequency: Value(item['weeklyFrequency'] as int?),
              color: Value(item['color'] as int? ?? 0xFF7C4DFF),
              icon: Value(item['icon'] as String?),
              isActive: Value((item['isActive'] as bool? ?? true) ? 1 : 0),
              showOnDashboard:
                  Value((item['showOnDashboard'] as bool? ?? true) ? 1 : 0),
              sortOrder: Value(item['sortOrder'] as int? ?? 0),
              trackStreak: Value((item['trackStreak'] as bool? ?? true) ? 1 : 0),
              createdAt: Value(DateTime.parse(item['createdAt'] as String)),
              updatedAt: Value(DateTime.parse(item['updatedAt'] as String)),
            ),
          );
        }
      }

      if (sections.contains('badHabits')) {
        final items = data['badHabits'] as List<dynamic>? ?? [];
        for (final item in items) {
          batch.insert(
            _db.badHabits,
            BadHabitsCompanion(
              id: Value(item['id'] as String),
              name: Value(item['name'] as String),
              description: Value(item['description'] as String?),
              color: Value(item['color'] as int? ?? 0xFFEF5350),
              icon: Value(item['icon'] as String?),
              isActive: Value((item['isActive'] as bool? ?? true) ? 1 : 0),
              sortOrder: Value(item['sortOrder'] as int? ?? 0),
              createdAt: Value(DateTime.parse(item['createdAt'] as String)),
            ),
          );
        }
      }

      if (sections.contains('projects')) {
        final items = data['projects'] as List<dynamic>? ?? [];
        for (final item in items) {
          batch.insert(
            _db.projects,
            ProjectsCompanion(
              id: Value(item['id'] as String),
              name: Value(item['name'] as String),
              description: Value(item['description'] as String?),
              color: Value(item['color'] as int? ?? 0xFF7C4DFF),
              icon: Value(item['icon'] as String?),
              totalPomodoroMinutes:
                  Value(item['totalPomodoroMinutes'] as int? ?? 0),
              isActive: Value((item['isActive'] as bool? ?? true) ? 1 : 0),
              sortOrder: Value(item['sortOrder'] as int? ?? 0),
              createdAt: Value(DateTime.parse(item['createdAt'] as String)),
              updatedAt: Value(DateTime.parse(item['updatedAt'] as String)),
            ),
          );
        }
      }

      // ── Children (FK to parents) ──
      if (sections.contains('tasks')) {
        final items = data['tasks'] as List<dynamic>? ?? [];
        for (final item in items) {
          batch.insert(
            _db.tasks,
            TasksCompanion(
              id: Value(item['id'] as String),
              title: Value(item['title'] as String),
              description: Value(item['description'] as String?),
              isCompleted: Value((item['isCompleted'] as bool? ?? false) ? 1 : 0),
              priority: Value(item['priority'] as int? ?? 1),
              categoryId: Value(item['categoryId'] as String?),
              createdAt: Value(DateTime.parse(item['createdAt'] as String)),
              updatedAt: Value(DateTime.parse(item['updatedAt'] as String)),
              dueDate: Value(item['dueDate'] != null
                  ? DateTime.parse(item['dueDate'] as String)
                  : null),
              isRecurring:
                  Value((item['isRecurring'] as bool? ?? false) ? 1 : 0),
              recurringRule: Value(item['recurringRule'] as String?),
              isFromHabit:
                  Value((item['isFromHabit'] as bool? ?? false) ? 1 : 0),
              habitId: Value(item['habitId'] as String?),
            ),
          );
        }
      }

      if (sections.contains('projectSubTasks')) {
        final items = data['projectSubTasks'] as List<dynamic>? ?? [];
        for (final item in items) {
          batch.insert(
            _db.projectSubTasks,
            ProjectSubTasksCompanion(
              id: Value(item['id'] as String),
              projectId: Value(item['projectId'] as String),
              title: Value(item['title'] as String),
              status: Value(item['status'] as int? ?? 0),
              sortOrder: Value(item['sortOrder'] as int? ?? 0),
              createdAt: Value(DateTime.parse(item['createdAt'] as String)),
              updatedAt: Value(DateTime.parse(item['updatedAt'] as String)),
            ),
          );
        }
      }

      if (sections.contains('subTasks')) {
        final items = data['subTasks'] as List<dynamic>? ?? [];
        for (final item in items) {
          batch.insert(
            _db.subTasks,
            SubTasksCompanion(
              id: Value(item['id'] as String),
              taskId: Value(item['taskId'] as String),
              title: Value(item['title'] as String),
              isCompleted: Value((item['isCompleted'] as bool? ?? false) ? 1 : 0),
              sortOrder: Value(item['sortOrder'] as int? ?? 0),
              createdAt: Value(DateTime.parse(item['createdAt'] as String)),
            ),
          );
        }
      }

      if (sections.contains('habitLogs')) {
        final items = data['habitLogs'] as List<dynamic>? ?? [];
        for (final item in items) {
          batch.insert(
            _db.habitLogs,
            HabitLogsCompanion(
              id: Value(item['id'] as String),
              habitId: Value(item['habitId'] as String),
              date: Value(DateTime.parse(item['date'] as String)),
              completedAt:
                  Value(DateTime.parse(item['completedAt'] as String)),
            ),
          );
        }
      }

      if (sections.contains('badHabitLogs')) {
        final items = data['badHabitLogs'] as List<dynamic>? ?? [];
        for (final item in items) {
          batch.insert(
            _db.badHabitLogs,
            BadHabitLogsCompanion(
              id: Value(item['id'] as String),
              badHabitId: Value(item['badHabitId'] as String),
              occurredAt: Value(DateTime.parse(item['occurredAt'] as String)),
              notes: Value(item['notes'] as String?),
            ),
          );
        }
      }

      if (sections.contains('pomodoroSessions')) {
        final items = data['pomodoroSessions'] as List<dynamic>? ?? [];
        for (final item in items) {
          batch.insert(
            _db.pomodoroSessions,
            PomodoroSessionsCompanion(
              id: Value(item['id'] as String),
              projectId: Value(item['projectId'] as String),
              projectSubTaskId:
                  Value(item['projectSubTaskId'] as String?),
              startTime: Value(DateTime.parse(item['startTime'] as String)),
              endTime: Value(item['endTime'] != null
                  ? DateTime.parse(item['endTime'] as String)
                  : null),
              plannedDurationMinutes:
                  Value(item['plannedDurationMinutes'] as int),
              actualDurationMinutes:
                  Value(item['actualDurationMinutes'] as int?),
              completed: Value((item['completed'] as bool? ?? false) ? 1 : 0),
              notes: Value(item['notes'] as String?),
            ),
          );
        }
      }
    });
  }
}

class BackupTooNewException implements Exception {
  final String message;
  const BackupTooNewException(this.message);

  @override
  String toString() => message;
}
