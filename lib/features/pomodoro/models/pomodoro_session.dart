class PomodoroSession {
  final String id;
  final String projectId;
  final String? projectSubTaskId;
  final DateTime startTime;
  final DateTime? endTime;
  final int plannedDurationMinutes;
  final int? actualDurationMinutes;
  final bool completed;
  final String? notes;

  const PomodoroSession({
    required this.id,
    required this.projectId,
    this.projectSubTaskId,
    required this.startTime,
    this.endTime,
    required this.plannedDurationMinutes,
    this.actualDurationMinutes,
    this.completed = false,
    this.notes,
  });

  PomodoroSession copyWith({
    String? id,
    String? projectId,
    String? projectSubTaskId,
    DateTime? startTime,
    DateTime? endTime,
    int? plannedDurationMinutes,
    int? actualDurationMinutes,
    bool? completed,
    String? notes,
  }) {
    return PomodoroSession(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      projectSubTaskId: projectSubTaskId ?? this.projectSubTaskId,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      plannedDurationMinutes:
          plannedDurationMinutes ?? this.plannedDurationMinutes,
      actualDurationMinutes: actualDurationMinutes ?? this.actualDurationMinutes,
      completed: completed ?? this.completed,
      notes: notes ?? this.notes,
    );
  }
}
