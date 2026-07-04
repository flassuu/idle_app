import 'dart:convert';

const currentSchemaVersion = 1;

const backupSections = [
  'categories',
  'tasks',
  'subTasks',
  'habits',
  'habitLogs',
  'badHabits',
  'badHabitLogs',
  'projects',
  'projectSubTasks',
  'pomodoroSessions',
];

final backupSectionTitles = <String, String Function(bool)>{
  'categories': (isRu) => isRu ? 'Категории' : 'Categories',
  'tasks': (isRu) => isRu ? 'Задачи' : 'Tasks',
  'subTasks': (isRu) => isRu ? 'Подзадачи' : 'Subtasks',
  'habits': (isRu) => isRu ? 'Привычки' : 'Habits',
  'habitLogs': (isRu) => isRu ? 'Журнал привычек' : 'Habit logs',
  'badHabits': (isRu) => isRu ? 'Аддикшены' : 'Bad habits',
  'badHabitLogs': (isRu) => isRu ? 'Журнал аддикшенов' : 'Bad habit logs',
  'projects': (isRu) => isRu ? 'Проекты' : 'Projects',
  'projectSubTasks': (isRu) => isRu ? 'Подзадачи проектов' : 'Project subtasks',
  'pomodoroSessions': (isRu) => isRu ? 'Сессии Pomodoro' : 'Pomodoro sessions',
};

class BackupPreview {
  final int schemaVersion;
  final String appVersion;
  final DateTime exportedAt;
  final Map<String, int> sectionCounts;

  const BackupPreview({
    required this.schemaVersion,
    required this.appVersion,
    required this.exportedAt,
    required this.sectionCounts,
  });

  static BackupPreview? fromJsonFile(String json) {
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      final data = map['data'] as Map<String, dynamic>?;
      final counts = <String, int>{};
      if (data != null) {
        for (final key in backupSections) {
          final items = data[key] as List<dynamic>?;
          if (items != null) {
            counts[key] = items.length;
          }
        }
      }
      return BackupPreview(
        schemaVersion: map['schemaVersion'] as int? ?? 0,
        appVersion: map['appVersion'] as String? ?? '',
        exportedAt: map['exportedAt'] != null
            ? DateTime.parse(map['exportedAt'] as String)
            : DateTime.now(),
        sectionCounts: counts,
      );
    } catch (_) {
      return null;
    }
  }
}
