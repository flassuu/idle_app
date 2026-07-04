import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'dart:io';

import '../../features/todo/models/task.dart';
import '../../features/todo/models/subtask.dart';
import '../../features/todo/models/category.dart';
import '../../features/habits/models/habit.dart';
import '../../features/pomodoro/models/project.dart';
import '../../features/pomodoro/models/project_subtask.dart';
import '../../features/pomodoro/models/pomodoro_session.dart';
import '../../features/bad_habits/models/bad_habit.dart';

part 'app_database.g.dart';

// ── Tables ──────────────────────────────────────────────────────────────────

@DataClassName('TaskDbModel')
class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  IntColumn get isCompleted => integer()();
  IntColumn get priority => integer()();
  TextColumn get categoryId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get dueDate => dateTime().nullable()();
  IntColumn get isRecurring => integer().withDefault(const Constant(0))();
  TextColumn get recurringRule => text().nullable()();
  IntColumn get isFromHabit => integer().withDefault(const Constant(0))();
  TextColumn get habitId => text().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SubTaskDbModel')
class SubTasks extends Table {
  TextColumn get id => text()();
  TextColumn get taskId => text()();
  TextColumn get title => text()();
  IntColumn get isCompleted => integer()();
  IntColumn get sortOrder => integer()();
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CategoryDbModel')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get color => integer()();
  TextColumn get icon => text().nullable()();
  IntColumn get sortOrder => integer()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('HabitDbModel')
class Habits extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  IntColumn get frequencyType => integer()();
  TextColumn get frequencyDays => text().nullable()();
  IntColumn get weeklyFrequency => integer().nullable()();
  IntColumn get color => integer()();
  TextColumn get icon => text().nullable()();
  IntColumn get isActive => integer().withDefault(const Constant(1))();
  IntColumn get showOnDashboard => integer().withDefault(const Constant(1))();
  IntColumn get sortOrder => integer()();
  IntColumn get trackStreak => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('HabitLogDbModel')
class HabitLogs extends Table {
  TextColumn get id => text()();
  TextColumn get habitId => text()();
  DateTimeColumn get date => dateTime()();
  DateTimeColumn get completedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ProjectDbModel')
class Projects extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  IntColumn get color => integer()();
  TextColumn get icon => text().nullable()();
  IntColumn get totalPomodoroMinutes =>
      integer().withDefault(const Constant(0))();
  IntColumn get isActive => integer().withDefault(const Constant(1))();
  IntColumn get sortOrder => integer()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ProjectSubTaskDbModel')
class ProjectSubTasks extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text()();
  TextColumn get title => text()();
  IntColumn get status => integer()();
  IntColumn get sortOrder => integer()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PomodoroSessionDbModel')
class PomodoroSessions extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text()();
  TextColumn get projectSubTaskId => text().nullable()();
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get endTime => dateTime().nullable()();
  IntColumn get plannedDurationMinutes => integer()();
  IntColumn get actualDurationMinutes => integer().nullable()();
  IntColumn get completed => integer()();
  TextColumn get notes => text().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('BadHabitDbModel')
class BadHabits extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  IntColumn get color => integer()();
  TextColumn get icon => text().nullable()();
  IntColumn get isActive => integer().withDefault(const Constant(1))();
  IntColumn get sortOrder => integer()();
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('BadHabitLogDbModel')
class BadHabitLogs extends Table {
  TextColumn get id => text()();
  TextColumn get badHabitId => text()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get notes => text().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

// ── Converters ──────────────────────────────────────────────────────────────

class Converters {
  static int priorityToInt(Priority p) => p.index;
  static Priority intToPriority(int i) => Priority.values[i];

  static int frequencyTypeToInt(FrequencyType f) => f.index;
  static FrequencyType intToFrequencyType(int i) => FrequencyType.values[i];

  static int subTaskStatusToInt(SubTaskStatus s) => s.index;
  static SubTaskStatus intToSubTaskStatus(int i) => SubTaskStatus.values[i];
}

// ── Database ────────────────────────────────────────────────────────────────

@DriftDatabase(
  tables: [
    Tasks,
    SubTasks,
    Categories,
    Habits,
    HabitLogs,
    Projects,
    ProjectSubTasks,
    PomodoroSessions,
    BadHabits,
    BadHabitLogs,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) async {
        await m.createAll();
      },
      onUpgrade: (m, from, to) async {
        if (from == 1) {
          await m.addColumn(tasks, tasks.categoryId);
          await m.addColumn(tasks, tasks.isRecurring);
          await m.addColumn(tasks, tasks.recurringRule);
          await m.addColumn(tasks, tasks.isFromHabit);
          await m.addColumn(tasks, tasks.habitId);
          await m.createTable(subTasks);
          await m.createTable(categories);
          await m.createTable(habits);
          await m.createTable(habitLogs);
          await m.createTable(projects);
          await m.createTable(projectSubTasks);
          await m.createTable(pomodoroSessions);
          await m.createTable(badHabits);
          await m.createTable(badHabitLogs);
        }
      },
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  TASKS
  // ═════════════════════════════════════════════════════════════════════════

  Future<void> insertTask(Task task) async {
    await into(tasks).insert(TasksCompanion(
      id: Value(task.id),
      title: Value(task.title),
      description: Value(task.description),
      isCompleted: Value(task.isCompleted ? 1 : 0),
      priority: Value(Converters.priorityToInt(task.priority)),
      categoryId: Value(task.categoryId),
      createdAt: Value(task.createdAt),
      updatedAt: Value(task.updatedAt),
      dueDate: Value(task.dueDate),
      isRecurring: Value(task.isRecurring ? 1 : 0),
      recurringRule: Value(task.recurringRule),
      isFromHabit: Value(task.isFromHabit ? 1 : 0),
      habitId: Value(task.habitId),
    ));
  }

  Future<void> updateTask(Task task) async {
    await (update(tasks)..where((t) => t.id.equals(task.id))).write(
      TasksCompanion(
        title: Value(task.title),
        description: Value(task.description),
        isCompleted: Value(task.isCompleted ? 1 : 0),
        priority: Value(Converters.priorityToInt(task.priority)),
        categoryId: Value(task.categoryId),
        updatedAt: Value(task.updatedAt),
        dueDate: Value(task.dueDate),
        isRecurring: Value(task.isRecurring ? 1 : 0),
        recurringRule: Value(task.recurringRule),
      ),
    );
  }

  Future<void> deleteTask(String id) async {
    await (delete(tasks)..where((t) => t.id.equals(id))).go();
  }

  Future<void> toggleTask(String id) async {
    final task = await (select(tasks)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (task != null) {
      await (update(tasks)..where((t) => t.id.equals(id))).write(
        TasksCompanion(
          isCompleted: Value(task.isCompleted == 1 ? 0 : 1),
          updatedAt: Value(DateTime.now()),
        ),
      );
    }
  }

  Stream<List<Task>> watchAllTasks() {
    return select(tasks).watch().map(
          (rows) => rows.map(_mapTask).toList(),
        );
  }

  Stream<List<Task>> watchTasksByDate(DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return (select(tasks)
          ..where((t) =>
              t.dueDate.isBetweenValues(startOfDay, endOfDay) |
              t.createdAt.isBetweenValues(startOfDay, endOfDay)))
        .watch()
        .map((rows) => rows.map(_mapTask).toList());
  }

  Stream<Task?> watchTaskById(String id) {
    return (select(tasks)..where((t) => t.id.equals(id)))
        .watchSingleOrNull()
        .map((row) => row != null ? _mapTask(row) : null);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  SUBTASKS
  // ═════════════════════════════════════════════════════════════════════════

  Future<void> insertSubTask(SubTask subTask) async {
    await into(subTasks).insert(SubTasksCompanion(
      id: Value(subTask.id),
      taskId: Value(subTask.taskId),
      title: Value(subTask.title),
      isCompleted: Value(subTask.isCompleted ? 1 : 0),
      sortOrder: Value(subTask.sortOrder),
      createdAt: Value(subTask.createdAt),
    ));
  }

  Future<void> updateSubTask(SubTask subTask) async {
    await (update(subTasks)..where((t) => t.id.equals(subTask.id))).write(
      SubTasksCompanion(
        title: Value(subTask.title),
        isCompleted: Value(subTask.isCompleted ? 1 : 0),
        sortOrder: Value(subTask.sortOrder),
      ),
    );
  }

  Future<void> deleteSubTask(String id) async {
    await (delete(subTasks)..where((t) => t.id.equals(id))).go();
  }

  Future<void> toggleSubTask(String id) async {
    final st = await (select(subTasks)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (st != null) {
      await (update(subTasks)..where((t) => t.id.equals(id))).write(
        SubTasksCompanion(isCompleted: Value(st.isCompleted == 1 ? 0 : 1)),
      );
    }
  }

  Future<void> toggleSubTasksByTaskId(String taskId, bool completed) async {
    await (update(subTasks)..where((t) => t.taskId.equals(taskId))).write(
      SubTasksCompanion(isCompleted: Value(completed ? 1 : 0)),
    );
  }

  Stream<List<SubTask>> watchSubTasks(String taskId) {
    return (select(subTasks)
          ..where((t) => t.taskId.equals(taskId))
          ..orderBy([(t) => OrderingTerm(expression: t.sortOrder)]))
        .watch()
        .map((rows) => rows.map(_mapSubTask).toList());
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  CATEGORIES
  // ═════════════════════════════════════════════════════════════════════════

  Future<void> insertCategory(TaskCategory category) async {
    await into(categories).insert(CategoriesCompanion(
      id: Value(category.id),
      name: Value(category.name),
      color: Value(category.color),
      icon: Value(category.icon),
      sortOrder: Value(category.sortOrder),
    ));
  }

  Future<void> updateCategory(TaskCategory category) async {
    await (update(categories)..where((t) => t.id.equals(category.id))).write(
      CategoriesCompanion(
        name: Value(category.name),
        color: Value(category.color),
        icon: Value(category.icon),
        sortOrder: Value(category.sortOrder),
      ),
    );
  }

  Future<void> deleteCategory(String id) async {
    await (delete(categories)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<TaskCategory>> watchCategories() {
    return select(categories)
        .watch()
        .map((rows) => rows.map(_mapCategory).toList());
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  HABITS
  // ═════════════════════════════════════════════════════════════════════════

  Future<void> insertHabit(Habit habit) async {
    await into(habits).insert(HabitsCompanion(
      id: Value(habit.id),
      name: Value(habit.name),
      description: Value(habit.description),
      frequencyType: Value(Converters.frequencyTypeToInt(habit.frequencyType)),
      frequencyDays: Value(habit.frequencyDays),
      weeklyFrequency: Value(habit.weeklyFrequency),
      color: Value(habit.color),
      icon: Value(habit.icon),
      isActive: Value(habit.isActive ? 1 : 0),
      showOnDashboard: Value(habit.showOnDashboard ? 1 : 0),
      sortOrder: Value(habit.sortOrder),
      trackStreak: Value(habit.trackStreak ? 1 : 0),
      createdAt: Value(habit.createdAt),
      updatedAt: Value(habit.updatedAt),
    ));
  }

  Future<void> updateHabit(Habit habit) async {
    await (update(habits)..where((t) => t.id.equals(habit.id))).write(
      HabitsCompanion(
        name: Value(habit.name),
        description: Value(habit.description),
        frequencyType: Value(Converters.frequencyTypeToInt(habit.frequencyType)),
        frequencyDays: Value(habit.frequencyDays),
        weeklyFrequency: Value(habit.weeklyFrequency),
        color: Value(habit.color),
        icon: Value(habit.icon),
        isActive: Value(habit.isActive ? 1 : 0),
        showOnDashboard: Value(habit.showOnDashboard ? 1 : 0),
        sortOrder: Value(habit.sortOrder),
        trackStreak: Value(habit.trackStreak ? 1 : 0),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteHabit(String id) async {
    await (delete(habits)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<Habit>> watchAllHabits() {
    return (select(habits)..orderBy([(t) => OrderingTerm(expression: t.sortOrder)]))
        .watch()
        .map((rows) => rows.map(_mapHabit).toList());
  }

  Stream<Habit?> watchHabitById(String id) {
    return (select(habits)..where((t) => t.id.equals(id)))
        .watchSingleOrNull()
        .map((row) => row != null ? _mapHabit(row) : null);
  }

  // ── Habit Logs ──

  Future<void> insertHabitLog(HabitLog log) async {
    await into(habitLogs).insert(HabitLogsCompanion(
      id: Value(log.id),
      habitId: Value(log.habitId),
      date: Value(log.date),
      completedAt: Value(log.completedAt),
    ));
  }

  Future<void> deleteHabitLog(String id) async {
    await (delete(habitLogs)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<HabitLog>> watchHabitLogs(String habitId) {
    return (select(habitLogs)
          ..where((t) => t.habitId.equals(habitId))
          ..orderBy([(t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc)]))
        .watch()
        .map((rows) => rows.map(_mapHabitLog).toList());
  }

  Future<HabitLog?> findTodayLog(String habitId) async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    final rows = await (select(habitLogs)
          ..where((t) =>
              t.habitId.equals(habitId) &
              t.date.isBetweenValues(start, end)))
        .get();
    return rows.isNotEmpty ? _mapHabitLog(rows.first) : null;
  }

  Future<HabitLog?> findLogByDate(String habitId, DateTime date) async {
    final rows = await (select(habitLogs)
          ..where((t) =>
              t.habitId.equals(habitId) &
              t.date.equals(date)))
        .get();
    return rows.isNotEmpty ? _mapHabitLog(rows.first) : null;
  }


  // ═════════════════════════════════════════════════════════════════════════
  //  PROJECTS (basic CRUD for future phases)
  // ═════════════════════════════════════════════════════════════════════════

  Future<void> insertProject(Project project) async {
    await into(projects).insert(ProjectsCompanion(
      id: Value(project.id),
      name: Value(project.name),
      description: Value(project.description),
      color: Value(project.color),
      icon: Value(project.icon),
      totalPomodoroMinutes: Value(project.totalPomodoroMinutes),
      isActive: Value(project.isActive ? 1 : 0),
      sortOrder: Value(project.sortOrder),
      createdAt: Value(project.createdAt),
      updatedAt: Value(project.updatedAt),
    ));
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  BAD HABITS (basic CRUD for future phases)
  // ═════════════════════════════════════════════════════════════════════════

  Future<void> insertBadHabit(BadHabit badHabit) async {
    await into(badHabits).insert(BadHabitsCompanion(
      id: Value(badHabit.id),
      name: Value(badHabit.name),
      description: Value(badHabit.description),
      color: Value(badHabit.color),
      icon: Value(badHabit.icon),
      isActive: Value(badHabit.isActive ? 1 : 0),
      sortOrder: Value(badHabit.sortOrder),
      createdAt: Value(badHabit.createdAt),
    ));
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  MAPPERS
  // ═════════════════════════════════════════════════════════════════════════

  Task _mapTask(TaskDbModel row) {
    return Task(
      id: row.id,
      title: row.title,
      description: row.description,
      isCompleted: row.isCompleted == 1,
      priority: Converters.intToPriority(row.priority),
      categoryId: row.categoryId,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      dueDate: row.dueDate,
      isRecurring: row.isRecurring == 1,
      recurringRule: row.recurringRule,
      isFromHabit: row.isFromHabit == 1,
      habitId: row.habitId,
    );
  }

  SubTask _mapSubTask(SubTaskDbModel row) {
    return SubTask(
      id: row.id,
      taskId: row.taskId,
      title: row.title,
      isCompleted: row.isCompleted == 1,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
    );
  }

  TaskCategory _mapCategory(CategoryDbModel row) {
    return TaskCategory(
      id: row.id,
      name: row.name,
      color: row.color,
      icon: row.icon,
      sortOrder: row.sortOrder,
    );
  }

  Habit _mapHabit(HabitDbModel row) {
    return Habit(
      id: row.id,
      name: row.name,
      description: row.description,
      frequencyType: Converters.intToFrequencyType(row.frequencyType),
      frequencyDays: row.frequencyDays,
      weeklyFrequency: row.weeklyFrequency,
      color: row.color,
      icon: row.icon,
      isActive: row.isActive == 1,
      showOnDashboard: row.showOnDashboard == 1,
      sortOrder: row.sortOrder,
      trackStreak: row.trackStreak == 1,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  HabitLog _mapHabitLog(HabitLogDbModel row) {
    return HabitLog(
      id: row.id,
      habitId: row.habitId,
      date: row.date.toLocal(),
      completedAt: row.completedAt.toLocal(),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  BULK READ — for backup export
  // ═════════════════════════════════════════════════════════════════════════

  Future<List<Task>> getAllTasks() =>
      select(tasks).get().then((rows) => rows.map(_mapTask).toList());

  Future<List<SubTask>> getAllSubTasks() =>
      select(subTasks).get().then((rows) => rows.map(_mapSubTask).toList());

  Future<List<TaskCategory>> getAllCategories() =>
      select(categories).get().then((rows) => rows.map(_mapCategory).toList());

  Future<List<Habit>> getAllHabits() =>
      select(habits).get().then((rows) => rows.map(_mapHabit).toList());

  Future<List<HabitLog>> getAllHabitLogs() =>
      select(habitLogs).get().then((rows) => rows.map(_mapHabitLog).toList());

  Future<List<BadHabit>> getAllBadHabits() => select(badHabits)
      .get()
      .then((rows) => rows.map((r) => BadHabit(
            id: r.id,
            name: r.name,
            description: r.description,
            color: r.color,
            icon: r.icon,
            isActive: r.isActive == 1,
            sortOrder: r.sortOrder,
            createdAt: r.createdAt,
          )).toList());

  Future<List<BadHabitLog>> getAllBadHabitLogs() => select(badHabitLogs)
      .get()
      .then((rows) => rows.map((r) => BadHabitLog(
            id: r.id,
            badHabitId: r.badHabitId,
            occurredAt: r.occurredAt,
            notes: r.notes,
          )).toList());

  Future<List<Project>> getAllProjects() =>
      select(projects).get().then((rows) => rows.map((r) => Project(
            id: r.id,
            name: r.name,
            description: r.description,
            color: r.color,
            icon: r.icon,
            totalPomodoroMinutes: r.totalPomodoroMinutes,
            isActive: r.isActive == 1,
            sortOrder: r.sortOrder,
            createdAt: r.createdAt,
            updatedAt: r.updatedAt,
          )).toList());

  Future<List<ProjectSubTask>> getAllProjectSubTasks() =>
      select(projectSubTasks).get().then((rows) => rows.map((r) => ProjectSubTask(
            id: r.id,
            projectId: r.projectId,
            title: r.title,
            status: Converters.intToSubTaskStatus(r.status),
            sortOrder: r.sortOrder,
            createdAt: r.createdAt,
            updatedAt: r.updatedAt,
          )).toList());

  Future<List<PomodoroSession>> getAllPomodoroSessions() =>
      select(pomodoroSessions).get().then((rows) => rows.map((r) => PomodoroSession(
            id: r.id,
            projectId: r.projectId,
            projectSubTaskId: r.projectSubTaskId,
            startTime: r.startTime,
            endTime: r.endTime,
            plannedDurationMinutes: r.plannedDurationMinutes,
            actualDurationMinutes: r.actualDurationMinutes,
            completed: r.completed == 1,
            notes: r.notes,
          )).toList());

  // ═════════════════════════════════════════════════════════════════════════
  //  BULK DELETE — for backup restore
  // ═════════════════════════════════════════════════════════════════════════

  Future<void> deleteAllPomodoroSessions() =>
      delete(pomodoroSessions).go();
  Future<void> deleteAllHabitLogs() => delete(habitLogs).go();
  Future<void> deleteAllBadHabitLogs() => delete(badHabitLogs).go();
  Future<void> deleteAllSubTasks() => delete(subTasks).go();
  Future<void> deleteAllTasks() => delete(tasks).go();
  Future<void> deleteAllProjectSubTasks() =>
      delete(projectSubTasks).go();
  Future<void> deleteAllProjects() => delete(projects).go();
  Future<void> deleteAllCategories() => delete(categories).go();
  Future<void> deleteAllHabits() => delete(habits).go();
  Future<void> deleteAllBadHabits() => delete(badHabits).go();
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'app.sqlite'));
    return NativeDatabase(file);
  });
}
