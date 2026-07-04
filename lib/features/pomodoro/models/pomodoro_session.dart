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

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'projectSubTaskId': projectSubTaskId,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime?.toIso8601String(),
        'plannedDurationMinutes': plannedDurationMinutes,
        'actualDurationMinutes': actualDurationMinutes,
        'completed': completed,
        'notes': notes,
      };

  factory PomodoroSession.fromJson(Map<String, dynamic> json) =>
      PomodoroSession(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        projectSubTaskId: json['projectSubTaskId'] as String?,
        startTime: DateTime.parse(json['startTime'] as String),
        endTime: json['endTime'] != null
            ? DateTime.parse(json['endTime'] as String)
            : null,
        plannedDurationMinutes: json['plannedDurationMinutes'] as int,
        actualDurationMinutes: json['actualDurationMinutes'] as int?,
        completed: json['completed'] as bool? ?? false,
        notes: json['notes'] as String?,
      );
}
