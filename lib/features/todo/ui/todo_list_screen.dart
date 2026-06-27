import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/smooth_appear_animation.dart';
import '../models/task.dart';
import '../models/category.dart';
import '../providers/todo_providers.dart';

enum _TaskFilter { all, today, upcoming, completed }

class TodoListScreen extends ConsumerStatefulWidget {
  const TodoListScreen({super.key});

  @override
  ConsumerState<TodoListScreen> createState() => _TodoListScreenState();
}

class _TodoListScreenState extends ConsumerState<TodoListScreen> {
  _TaskFilter _filter = _TaskFilter.all;
  String _searchQuery = '';
  bool _showSearch = false;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: SmoothAppearAnimation(
          delayMs: 50,
          slideY: -8,
          child: _showSearch
              ? TextField(
                  controller: _searchController,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: l10n.search,
                    border: InputBorder.none,
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                )
              : Text(l10n.tasks),
        ),
        actions: [
          IconButton(
            icon: Icon(_showSearch ? Icons.close : Icons.search),
            onPressed: () => setState(() {
              _showSearch = !_showSearch;
              if (!_showSearch) {
                _searchQuery = '';
                _searchController.clear();
              }
            }),
          ),
        ],
      ),
      body: SmoothAppearAnimation(
        delayMs: 120,
        slideY: 20,
        child: _TaskListContent(
          filter: _filter,
          searchQuery: _searchQuery,
          onFilterChanged: (f) => setState(() => _filter = f),
        ),
      ),
      floatingActionButton: SmoothAppearAnimation(
        delayMs: 240,
        slideY: 24,
        child: FloatingActionButton.extended(
          heroTag: 'add_task',
          onPressed: () => _showCreateSheet(context),
          icon: const Icon(Icons.add),
          label: Text(AppLocalizations.of(context).addTask),
        ),
      ),
    );
  }

  void _showCreateSheet(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController();
    final descController = TextEditingController();
    var selectedPriority = Priority.medium;
    var selectedCategoryId = null as String?;
    var selectedDate = null as DateTime?;
    var isRecurring = false;

    final sheetColorScheme = Theme.of(context).colorScheme;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final categoriesAsync = ref.watch(categoryListProvider);
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
                padding: EdgeInsets.only(
                  left: 24,
                  right: 24,
                  top: 24,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.createTask, style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 16),
                      TextField(
                        controller: titleController,
                        autofocus: true,
                        decoration: InputDecoration(
                          labelText: l10n.taskTitle,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: l10n.description,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(l10n.priority, style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(height: 8),
                      SegmentedButton<Priority>(
                        segments: [
                          ButtonSegment(value: Priority.low, label: Text(l10n.low), icon: const Icon(Icons.arrow_downward, size: 16)),
                          ButtonSegment(value: Priority.medium, label: Text(l10n.medium), icon: const Icon(Icons.remove, size: 16)),
                          ButtonSegment(value: Priority.high, label: Text(l10n.high), icon: const Icon(Icons.arrow_upward, size: 16)),
                        ],
                        selected: {selectedPriority},
                        onSelectionChanged: (v) => setSheetState(() => selectedPriority = v.first),
                      ),
                      const SizedBox(height: 16),
                      Text(l10n.category, style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(height: 8),
                      categoriesAsync.when(
                        data: (cats) => DropdownButtonFormField<String?>(
                          initialValue: selectedCategoryId,
                          decoration: const InputDecoration(border: OutlineInputBorder()),
                          hint: Text(l10n.selectCategory),
                          items: [
                            DropdownMenuItem(value: null, child: Text(l10n.noDate)),
                            ...cats.map((c) => DropdownMenuItem(
                                  value: c.id,
                                  child: Row(
                                    children: [
                                      Icon(Icons.folder, size: 18, color: c.colorValue),
                                      const SizedBox(width: 8),
                                      Text(c.name),
                                    ],
                                  ),
                                )),
                          ],
                          onChanged: (v) => setSheetState(() => selectedCategoryId = v),
                        ),
                        error: (_, _) => const SizedBox(),
                        loading: () => const SizedBox(),
                      ),
                      const SizedBox(height: 16),
                      Text(l10n.dueDate, style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: ctx,
                            initialDate: selectedDate ?? DateTime.now(),
                            firstDate: DateTime.now().subtract(const Duration(days: 365)),
                            lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                          );
                          if (date != null) setSheetState(() => selectedDate = date);
                        },
                        icon: Icon(selectedDate != null ? Icons.edit_calendar : Icons.calendar_today, size: 18),
                        label: Text(selectedDate != null ? '${selectedDate!.day}.${selectedDate!.month}.${selectedDate!.year}' : l10n.selectDate),
                      ),
                      if (selectedDate != null)
                        TextButton(
                          onPressed: () => setSheetState(() => selectedDate = null),
                          child: Text(l10n.clear, style: TextStyle(color: sheetColorScheme.error)),
                        ),
                      const SizedBox(height: 16),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: () async {
                          final title = titleController.text.trim();
                          if (title.isEmpty) return;
                          await ref.read(taskActionsProvider).createNew(
                            title: title,
                            description: descController.text.trim().isEmpty ? null : descController.text.trim(),
                            priority: selectedPriority,
                            categoryId: selectedCategoryId,
                            dueDate: selectedDate,
                            isRecurring: isRecurring,
                          );
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                        ),
                        child: Text(l10n.createTask),
                      ),
                    ],
                  ),
                ),
              );
          },
        );
      },
    );
  }
}

class _TaskListContent extends ConsumerWidget {
  final _TaskFilter filter;
  final String searchQuery;
  final ValueChanged<_TaskFilter> onFilterChanged;

  const _TaskListContent({
    required this.filter,
    required this.searchQuery,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tasksAsync = ref.watch(taskListProvider);
    final categoriesAsync = ref.watch(categoryListProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return tasksAsync.when(
      data: (tasks) {
        final filtered = _applyFilters(tasks, filter, searchQuery);
        final isEmpty = tasks.isEmpty;
        final noMatch = !isEmpty && filtered.isEmpty;

        return Column(
          children: [
            _FilterBar(
              current: filter,
              l10n: l10n,
              onChanged: onFilterChanged,
            ),
            Expanded(
              child: RepaintBoundary(
                child: isEmpty
                    ? _EmptyState(colorScheme: colorScheme, l10n: l10n)
                    : noMatch
                        ? _NoMatchState(colorScheme: colorScheme, l10n: l10n)
                        : categoriesAsync.when(
                            data: (categories) {
                              final catMap = {for (final c in categories) c.id: c};
                              return _buildTaskList(filtered, catMap, filter, l10n, colorScheme, ref);
                            },
                            error: (_, _) => _buildTaskList(filtered, {}, filter, l10n, colorScheme, ref),
                            loading: () => _buildTaskList(filtered, {}, filter, l10n, colorScheme, ref),
                          ),
              ),
            ),
          ],
        );
      },
      error: (e, _) => Center(child: Text('Error: $e')),
      loading: () => const Center(child: CircularProgressIndicator()),
    );
  }

  List<Task> _applyFilters(List<Task> tasks, _TaskFilter filter, String searchQuery) {
    var result = tasks;

    result = switch (filter) {
      _TaskFilter.today => result.where((t) => _isToday(t.dueDate)).toList(),
      _TaskFilter.upcoming =>
        result.where((t) => !_isToday(t.dueDate) && !t.isCompleted).toList(),
      _TaskFilter.completed => result.where((t) => t.isCompleted).toList(),
      _TaskFilter.all => result,
    };

    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      result = result.where((t) => t.title.toLowerCase().contains(q)).toList();
    }

    return result;
  }

  Widget _buildTaskList(
    List<Task> tasks,
    Map<String, TaskCategory> catMap,
    _TaskFilter filter,
    AppLocalizations l10n,
    ColorScheme colorScheme,
    WidgetRef ref,
  ) {
    if (filter != _TaskFilter.all) {
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        children: tasks.map((t) => _TaskTile(task: t, catMap: catMap, ref: ref)).toList(),
      );
    }

    final todayTasks = tasks.where((t) => _isToday(t.dueDate)).toList();
    final upcomingTasks = tasks.where((t) => !_isToday(t.dueDate) && !t.isCompleted).toList();
    final completedTasks = tasks.where((t) => t.isCompleted).toList();

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      children: [
        if (todayTasks.isNotEmpty) ...[
          _SectionHeader(title: l10n.today, count: todayTasks.length, colorScheme: colorScheme),
          ...todayTasks.map((t) => _TaskTile(task: t, catMap: catMap, ref: ref)),
          const SizedBox(height: 8),
        ],
        if (upcomingTasks.isNotEmpty) ...[
          _SectionHeader(title: l10n.upcoming, count: upcomingTasks.length, colorScheme: colorScheme),
          ...upcomingTasks.map((t) => _TaskTile(task: t, catMap: catMap, ref: ref)),
          const SizedBox(height: 8),
        ],
        if (completedTasks.isNotEmpty) ...[
          _SectionHeader(title: l10n.completed, count: completedTasks.length, colorScheme: colorScheme),
          ...completedTasks.map((t) => _TaskTile(task: t, catMap: catMap, ref: ref)),
        ],
      ],
    );
  }

  bool _isToday(DateTime? date) {
    if (date == null) return false;
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }
}

class _FilterBar extends StatelessWidget {
  final _TaskFilter current;
  final AppLocalizations l10n;
  final ValueChanged<_TaskFilter> onChanged;

  const _FilterBar({
    required this.current,
    required this.l10n,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final chips = _TaskFilter.values.map((f) {
      final selected = f == current;
      final label = switch (f) {
        _TaskFilter.all => l10n.all,
        _TaskFilter.today => l10n.today,
        _TaskFilter.upcoming => l10n.upcoming,
        _TaskFilter.completed => l10n.completed,
      };
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: FilterChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onChanged(f),
        ),
      );
    }).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: chips),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final ColorScheme colorScheme;

  const _SectionHeader({
    required this.title,
    required this.count,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 8),
      child: Row(
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                color: colorScheme.onPrimaryContainer,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final ColorScheme colorScheme;
  final AppLocalizations l10n;

  const _EmptyState({required this.colorScheme, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.checklist_outlined, size: 64,
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4)),
          const SizedBox(height: 16),
          Text(l10n.noTasks,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: colorScheme.onSurfaceVariant)),
          const SizedBox(height: 8),
          Text(l10n.noTasksHint,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6))),
        ],
      ),
    );
  }
}

class _NoMatchState extends StatelessWidget {
  final ColorScheme colorScheme;
  final AppLocalizations l10n;

  const _NoMatchState({required this.colorScheme, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(l10n.noTasksFiltered,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: colorScheme.onSurfaceVariant)),
    );
  }
}

class _TaskTile extends StatelessWidget {
  final Task task;
  final Map<String, TaskCategory> catMap;
  final WidgetRef ref;

  const _TaskTile({
    required this.task,
    required this.catMap,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    final priorityColor = switch (task.priority) {
      Priority.low => Colors.green,
      Priority.medium => Colors.orange,
      Priority.high => Colors.red,
    };

    final category = task.categoryId != null ? catMap[task.categoryId] : null;

    return Dismissible(
      key: ValueKey('task-${task.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: colorScheme.error,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.delete_outline, color: colorScheme.onError),
      ),
      confirmDismiss: (_) async => true,
      onDismissed: (_) async {
        await ref.read(taskActionsProvider).delete(task.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.taskDeleted),
              action: SnackBarAction(
                label: l10n.undo,
                onPressed: () {
                  ref.read(taskActionsProvider).create(task);
                },
              ),
            ),
          );
        }
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 4),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.push('/tasks/${task.id}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: [
                Checkbox(
                  value: task.isCompleted,
                  onChanged: (_) => ref.read(taskActionsProvider).toggle(task.id),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: TextStyle(
                          decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                          color: task.isCompleted ? colorScheme.onSurfaceVariant : colorScheme.onSurface,
                        ),
                      ),
                      if (task.dueDate != null || category != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              if (category != null) ...[
                                Icon(Icons.folder, size: 12, color: category.colorValue),
                                const SizedBox(width: 4),
                                Text(
                                  category.name,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: category.colorValue,
                                      ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              if (task.dueDate != null)
                                Text(
                                  _formatDate(task.dueDate!, l10n),
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: _isOverdue(task.dueDate!)
                                            ? colorScheme.error
                                            : colorScheme.onSurfaceVariant,
                                      ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: priorityColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const Icon(Icons.chevron_right, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _isOverdue(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(date.year, date.month, date.day);
    return dueDay.isBefore(today);
  }

  String _formatDate(DateTime date, AppLocalizations l10n) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(date.year, date.month, date.day);
    final diff = dueDay.difference(today).inDays;
    if (diff == 0) return l10n.today;
    if (diff == 1) return l10n.tomorrow;
    if (diff < 7 && diff > 0) return '${date.day}.${date.month}';
    if (diff < 0 && diff > -7) return '${diff.abs()} ${l10n.daysAgo}';
    return '${date.day}.${date.month}.${date.year}';
  }
}
