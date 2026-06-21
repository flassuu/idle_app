enum Priority { low, medium, high }

class Task {
  static const _sentinel = Object();

  final String id;
  final String title;
  final String? description;
  final bool isCompleted;
  final Priority priority;
  final String? categoryId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? dueDate;
  final bool isRecurring;
  final String? recurringRule;
  final bool isFromHabit;
  final String? habitId;

  const Task({
    required this.id,
    required this.title,
    this.description,
    this.isCompleted = false,
    this.priority = Priority.medium,
    this.categoryId,
    required this.createdAt,
    required this.updatedAt,
    this.dueDate,
    this.isRecurring = false,
    this.recurringRule,
    this.isFromHabit = false,
    this.habitId,
  });

  Task copyWith({
    String? id,
    String? title,
    String? description,
    bool? isCompleted,
    Priority? priority,
    String? categoryId,
    DateTime? createdAt,
    DateTime? updatedAt,
    Object? dueDate = _sentinel,
    bool? isRecurring,
    Object? recurringRule = _sentinel,
    bool? isFromHabit,
    Object? habitId = _sentinel,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      priority: priority ?? this.priority,
      categoryId: categoryId ?? this.categoryId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      dueDate: dueDate == _sentinel ? this.dueDate : dueDate as DateTime?,
      isRecurring: isRecurring ?? this.isRecurring,
      recurringRule: recurringRule == _sentinel ? this.recurringRule : recurringRule as String?,
      isFromHabit: isFromHabit ?? this.isFromHabit,
      habitId: habitId == _sentinel ? this.habitId : habitId as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'isCompleted': isCompleted,
        'priority': priority.index,
        'categoryId': categoryId,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'dueDate': dueDate?.toIso8601String(),
        'isRecurring': isRecurring,
        'recurringRule': recurringRule,
        'isFromHabit': isFromHabit,
        'habitId': habitId,
      };

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        isCompleted: json['isCompleted'] as bool? ?? false,
        priority: Priority.values[json['priority'] as int? ?? 1],
        categoryId: json['categoryId'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        dueDate: json['dueDate'] != null
            ? DateTime.parse(json['dueDate'] as String)
            : null,
        isRecurring: json['isRecurring'] as bool? ?? false,
        recurringRule: json['recurringRule'] as String?,
        isFromHabit: json['isFromHabit'] as bool? ?? false,
        habitId: json['habitId'] as String?,
      );
}
