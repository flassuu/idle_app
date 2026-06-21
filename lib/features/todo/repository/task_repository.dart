import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../models/task.dart';
import '../models/subtask.dart';
import '../models/category.dart';

const _uuid = Uuid();

class TaskRepository {
  final AppDatabase _db;

  TaskRepository(this._db);

  // ── Tasks ──

  Stream<List<Task>> watchAll() => _db.watchAllTasks();

  Stream<List<Task>> watchByDate(DateTime date) =>
      _db.watchTasksByDate(date);

  Stream<Task?> watchById(String id) => _db.watchTaskById(id);

  Future<void> create(Task task) => _db.insertTask(task);

  Future<Task> createNew({
    required String title,
    String? description,
    Priority priority = Priority.medium,
    String? categoryId,
    DateTime? dueDate,
    bool isRecurring = false,
    String? recurringRule,
  }) async {
    final now = DateTime.now();
    final task = Task(
      id: _uuid.v4(),
      title: title,
      description: description,
      priority: priority,
      categoryId: categoryId,
      createdAt: now,
      updatedAt: now,
      dueDate: dueDate,
      isRecurring: isRecurring,
      recurringRule: recurringRule,
    );
    await _db.insertTask(task);
    return task;
  }

  Future<void> update(Task task) => _db.updateTask(task);

  Future<void> delete(String id) => _db.deleteTask(id);

  Future<void> toggle(String id) => _db.toggleTask(id);

  // ── Subtasks ──

  Stream<List<SubTask>> watchSubTasks(String taskId) =>
      _db.watchSubTasks(taskId);

  Future<void> createSubTask({
    required String taskId,
    required String title,
  }) async {
    final subTask = SubTask(
      id: _uuid.v4(),
      taskId: taskId,
      title: title,
      createdAt: DateTime.now(),
    );
    await _db.insertSubTask(subTask);
  }

  Future<void> toggleSubTask(String id) => _db.toggleSubTask(id);

  Future<void> deleteSubTask(String id) => _db.deleteSubTask(id);

  Future<void> completeAllSubTasks(String taskId, bool completed) =>
      _db.toggleSubTasksByTaskId(taskId, completed);

  // ── Categories ──

  Stream<List<TaskCategory>> watchCategories() => _db.watchCategories();

  Future<void> createCategory({
    required String name,
    int color = 0xFF7C4DFF,
    String? icon,
  }) async {
    final categories = await _db.watchCategories().first;
    final category = TaskCategory(
      id: _uuid.v4(),
      name: name,
      color: color,
      icon: icon,
      sortOrder: categories.length,
    );
    await _db.insertCategory(category);
  }

  Future<void> deleteCategory(String id) => _db.deleteCategory(id);
}
