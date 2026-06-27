import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../models/task.dart';
import '../models/subtask.dart';
import '../providers/todo_providers.dart';

class TodoDetailScreen extends ConsumerStatefulWidget {
  final String id;

  const TodoDetailScreen({super.key, required this.id});

  @override
  ConsumerState<TodoDetailScreen> createState() => _TodoDetailScreenState();
}

class _TodoDetailScreenState extends ConsumerState<TodoDetailScreen> {
  late TextEditingController _titleController;
  late TextEditingController _descController;
  Task? _currentTask;
  Priority _priority = Priority.medium;
  String? _categoryId;
  DateTime? _dueDate;
  bool _isDirty = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _descController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _initFromTask(Task task) {
    _currentTask = task;
    if (_initialized) return;
    _titleController.text = task.title;
    _descController.text = task.description ?? '';
    _priority = task.priority;
    _categoryId = task.categoryId;
    _dueDate = task.dueDate;
    _initialized = true;
  }

  void _markDirty() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  Future<void> _save() async {
    final task = _currentTask;
    if (task == null) return;

    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    final updated = task.copyWith(
      title: title,
      description: _descController.text.trim().isEmpty
          ? null
          : _descController.text.trim(),
      priority: _priority,
      categoryId: _categoryId,
      dueDate: _dueDate,
      updatedAt: DateTime.now(),
    );
    await ref.read(taskActionsProvider).update(updated);
    if (mounted) setState(() => _isDirty = false);
  }

  Future<void> _delete() async {
    await ref.read(taskActionsProvider).delete(widget.id);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final taskAsync = ref.watch(taskProvider(widget.id));
    final categoriesAsync = ref.watch(categoryListProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return taskAsync.when(
      data: (task) {
        if (task == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text('Task not found')),
          );
        }

        _initFromTask(task);

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                if (_isDirty) _save();
                context.pop();
              },
            ),
            title: Text(l10n.edit),
            actions: [
              if (_isDirty)
                IconButton(
                  icon: const Icon(Icons.save),
                  onPressed: _save,
                ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: _delete,
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Header with title and date
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: task.isCompleted,
                            onChanged: (_) {
                              ref.read(taskActionsProvider).toggle(task.id);
                            },
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _titleController,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    decoration: task.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                              onChanged: (_) => _markDirty(),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${l10n.created} ${_formatDate(task.createdAt)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Description
              Text(l10n.description, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              TextField(
                controller: _descController,
                maxLines: 3,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  hintText: l10n.addDescription,
                ),
                onChanged: (_) => _markDirty(),
              ),
              const SizedBox(height: 16),

              // Priority
              Text(l10n.priority, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<Priority>(
                segments: [
                  ButtonSegment(
                    value: Priority.low,
                    label: Text(l10n.low),
                    icon: const Icon(Icons.arrow_downward, size: 16),
                  ),
                  ButtonSegment(
                    value: Priority.medium,
                    label: Text(l10n.medium),
                    icon: const Icon(Icons.remove, size: 16),
                  ),
                  ButtonSegment(
                    value: Priority.high,
                    label: Text(l10n.high),
                    icon: const Icon(Icons.arrow_upward, size: 16),
                  ),
                ],
                selected: {_priority},
                onSelectionChanged: (v) {
                  setState(() => _priority = v.first);
                  _markDirty();
                },
              ),
              const SizedBox(height: 16),

              // Category
              Text(l10n.category, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              categoriesAsync.when(
                data: (cats) => DropdownButtonFormField<String?>(
                  initialValue: _categoryId,
                  decoration: const InputDecoration(border: OutlineInputBorder()),
                  hint: Text(l10n.selectCategory),
                  items: [
                    DropdownMenuItem(value: null, child: Text(l10n.none)),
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
                  onChanged: (v) {
                    setState(() => _categoryId = v);
                    _markDirty();
                  },
                ),
                error: (_, _) => const SizedBox(),
                loading: () => const SizedBox(),
              ),
              const SizedBox(height: 16),

              // Due date
              Text(l10n.dueDate, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _dueDate ?? DateTime.now(),
                          firstDate:
                              DateTime.now().subtract(const Duration(days: 365)),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365 * 5)),
                        );
                        if (date != null) {
                          setState(() => _dueDate = date);
                          _markDirty();
                        }
                      },
                      icon: Icon(
                        _dueDate != null ? Icons.edit_calendar : Icons.calendar_today,
                        size: 18,
                      ),
                      label: Text(
                        _dueDate != null
                            ? '${_dueDate!.day}.${_dueDate!.month}.${_dueDate!.year}'
                            : l10n.selectDate,
                      ),
                    ),
                  ),
                  if (_dueDate != null)
                    IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        setState(() => _dueDate = null);
                        _markDirty();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 24),

              // Subtasks
              _SubTaskSection(taskId: widget.id, ref: ref),
            ],
          ),
        );
      },
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Error: $e')),
      ),
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}.${date.month}.${date.year}';
  }
}

class _SubTaskSection extends ConsumerStatefulWidget {
  final String taskId;
  final WidgetRef ref;

  const _SubTaskSection({required this.taskId, required this.ref});

  @override
  ConsumerState<_SubTaskSection> createState() => _SubTaskSectionState();
}

class _SubTaskSectionState extends ConsumerState<_SubTaskSection> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final subTasksAsync = ref.watch(subTaskListProvider(widget.taskId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.subtasks,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        subTasksAsync.when(
          data: (subTasks) {
            final typed = subTasks.cast<SubTask>();
            return Column(
              children: [
                ...typed.map((st) => _SubTaskTile(
                      subTask: st,
                      ref: ref,
                    )),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        decoration: InputDecoration(
                          hintText: l10n.addSubtask,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        onSubmitted: _addSubTask,
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      onPressed: () => _addSubTask(_controller.text),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.add),
                    ),
                  ],
                ),
              ],
            );
          },
          error: (e, _) => Text('Error: $e'),
          loading: () => const LinearProgressIndicator(),
        ),
      ],
    );
  }

  void _addSubTask(String text) {
    final title = text.trim();
    if (title.isEmpty) return;
    ref.read(taskActionsProvider).createSubTask(
          taskId: widget.taskId,
          title: title,
        );
    _controller.clear();
  }
}

class _SubTaskTile extends StatelessWidget {
  final SubTask subTask;
  final WidgetRef ref;

  const _SubTaskTile({required this.subTask, required this.ref});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        dense: true,
        leading: Checkbox(
          value: subTask.isCompleted,
          onChanged: (_) =>
              ref.read(taskActionsProvider).toggleSubTask(subTask.id),
        ),
        title: Text(
          subTask.title,
          style: TextStyle(
            decoration: subTask.isCompleted ? TextDecoration.lineThrough : null,
          ),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.close, size: 18),
          onPressed: () =>
              ref.read(taskActionsProvider).deleteSubTask(subTask.id),
        ),
      ),
    );
  }
}
