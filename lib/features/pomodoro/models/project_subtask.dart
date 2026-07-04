import 'project.dart';

class ProjectSubTask {
  final String id;
  final String projectId;
  final String title;
  final SubTaskStatus status;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProjectSubTask({
    required this.id,
    required this.projectId,
    required this.title,
    this.status = SubTaskStatus.backlog,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  ProjectSubTask copyWith({
    String? id,
    String? projectId,
    String? title,
    SubTaskStatus? status,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProjectSubTask(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      title: title ?? this.title,
      status: status ?? this.status,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'title': title,
        'status': status.index,
        'sortOrder': sortOrder,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ProjectSubTask.fromJson(Map<String, dynamic> json) => ProjectSubTask(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        title: json['title'] as String,
        status: SubTaskStatus.values[json['status'] as int? ?? 0],
        sortOrder: json['sortOrder'] as int? ?? 0,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
}
