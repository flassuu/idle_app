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
}
