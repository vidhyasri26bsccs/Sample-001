import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  TaskFilter _filter = TaskFilter.pending;
  bool _showOverview = false;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final tasks = appState.filteredTasks(_filter);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Caregiving Tasks'),
        actions: [
          IconButton(
            tooltip: _showOverview ? 'Show task list' : 'Shared overview',
            icon: Icon(_showOverview ? Icons.list_alt_rounded : Icons.dashboard_outlined),
            onPressed: () => setState(() => _showOverview = !_showOverview),
          ),
        ],
      ),
      body: _showOverview
          ? _SharedOverview(appState: appState)
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.xs),
                  child: InfoCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    color: colorScheme.secondaryContainer.withValues(alpha: 0.45),
                    child: Row(
                      children: [
                        Icon(Icons.groups_outlined, size: 18, color: colorScheme.onSecondaryContainer),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Share responsibilities clearly. This local demo keeps task assignments on this device.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  child: Row(
                    children: [
                      _filterChip('Pending', TaskFilter.pending),
                      const SizedBox(width: AppSpacing.sm),
                      _filterChip('In Progress', TaskFilter.inProgress),
                      const SizedBox(width: AppSpacing.sm),
                      _filterChip('Completed', TaskFilter.completed),
                      const SizedBox(width: AppSpacing.sm),
                      _filterChip('All', TaskFilter.all),
                    ],
                  ),
                ),
                Expanded(
                  child: tasks.isEmpty
                      ? EmptyStateView(
                          icon: Icons.task_alt_outlined,
                          title: 'No tasks here',
                          message: _filter == TaskFilter.completed
                              ? 'Completed caregiving tasks will appear here.'
                              : 'Add a task to keep daily care organized and share responsibilities.',
                          actionLabel: _filter == TaskFilter.completed ? null : 'Add Task',
                          onAction: _filter == TaskFilter.completed ? null : () => _openTaskSheet(context),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, 96),
                          itemCount: tasks.length,
                          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, index) => _TaskCard(
                            task: tasks[index],
                            onEdit: () => _openTaskSheet(context, existing: tasks[index]),
                          ),
                        ),
                ),
              ],
            ),
      floatingActionButton: _showOverview
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openTaskSheet(context),
              icon: const Icon(Icons.add_task_rounded),
              label: const Text('Add Task'),
            ),
    );
  }

  Widget _filterChip(String label, TaskFilter value) {
    return ChoiceChip(
      label: Text(label),
      selected: _filter == value,
      onSelected: (_) => setState(() => _filter = value),
    );
  }

  void _openTaskSheet(BuildContext context, {CareTask? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _TaskFormSheet(existing: existing),
    );
  }
}

class _SharedOverview extends StatelessWidget {
  final AppState appState;
  const _SharedOverview({required this.appState});

  @override
  Widget build(BuildContext context) {
    final byMember = <String, List<CareTask>>{};
    for (final m in AppState.familyMembers) {
      byMember[m] = appState.tasks.where((t) => t.assignee == m).toList();
    }
    final upcoming = appState.upcomingTasks.take(5).toList();
    final completed = appState.tasks.where((t) => t.isCompleted).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        const SectionHeader(title: 'Upcoming Tasks'),
        const SizedBox(height: AppSpacing.xs),
        if (upcoming.isEmpty)
          const InfoCard(child: Text('No upcoming tasks. Add a task to plan care together.'))
        else
          ...upcoming.map((t) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: InfoCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: _PriorityDot(priority: t.priority),
                    title: Text(t.title),
                    subtitle: Text('${t.assignee} • ${DateFormat('MMM d, h:mm a').format(t.dueDateTime)} • ${_statusLabel(t.status)}'),
                  ),
                ),
              )),
        const SizedBox(height: AppSpacing.md),
        const SectionHeader(title: 'Responsibilities by Family Member'),
        const SizedBox(height: AppSpacing.xs),
        ...byMember.entries.map((entry) {
          final total = entry.value.length;
          final done = entry.value.where((t) => t.isCompleted).length;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: InfoCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Text(entry.key.isNotEmpty ? entry.key[0] : '?')),
                title: Text(entry.key),
                subtitle: Text(total == 0 ? 'No tasks assigned' : '$done of $total completed • ${total - done} remaining'),
                trailing: total == 0
                    ? null
                    : SizedBox(
                        width: 64,
                        child: LinearProgressIndicator(
                          value: total == 0 ? 0 : done / total,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
              ),
            ),
          );
        }),
        const SizedBox(height: AppSpacing.md),
        const SectionHeader(title: 'Recently Completed'),
        const SizedBox(height: AppSpacing.xs),
        if (completed.isEmpty)
          const InfoCard(child: Text('Completed activities will appear here.'))
        else
          ...completed.take(5).map((t) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: InfoCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.check_circle_rounded, color: Colors.green),
                    title: Text(t.title),
                    subtitle: Text('${t.assignee} • Completed ${DateFormat('MMM d').format(t.updatedAt)}'),
                  ),
                ),
              )),
      ],
    );
  }
}

String _statusLabel(TaskStatus status) {
  switch (status) {
    case TaskStatus.pending:
      return 'Pending';
    case TaskStatus.inProgress:
      return 'In Progress';
    case TaskStatus.completed:
      return 'Completed';
  }
}

class _PriorityDot extends StatelessWidget {
  final TaskPriority priority;
  const _PriorityDot({required this.priority});

  @override
  Widget build(BuildContext context) {
    final color = switch (priority) {
      TaskPriority.high => Colors.redAccent,
      TaskPriority.medium => Colors.orange,
      TaskPriority.low => Colors.green,
    };
    return CircleAvatar(
      radius: 10,
      backgroundColor: color.withValues(alpha: 0.2),
      child: CircleAvatar(radius: 5, backgroundColor: color),
    );
  }
}

class _TaskCard extends StatelessWidget {
  final CareTask task;
  final VoidCallback onEdit;

  const _TaskCard({required this.task, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final appState = context.read<AppState>();
    final colorScheme = Theme.of(context).colorScheme;
    final dueText = DateFormat('EEE, MMM d • h:mm a').format(task.dueDateTime);

    return InfoCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: ListTile(
        leading: Checkbox(
          value: task.isCompleted,
          onChanged: (_) => appState.toggleTaskCompletion(task.id),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                task.title,
                style: TextStyle(
                  decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            _PriorityBadge(priority: task.priority),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (task.description.trim().isNotEmpty) Text(task.description),
            const SizedBox(height: 4),
            Text(
              '$dueText • ${task.assignee}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: task.isDueSoon && !task.isCompleted ? colorScheme.error : colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _statusChip(context, 'Pending', TaskStatus.pending),
                _statusChip(context, 'In Progress', TaskStatus.inProgress),
                _statusChip(context, 'Done', TaskStatus.completed),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) async {
            if (value == 'edit') {
              onEdit();
            } else if (value == 'delete') {
              final confirmed = await confirmActionDialog(
                context,
                title: 'Delete task?',
                message: 'Remove "${task.title}" from your task list?',
                confirmLabel: 'Delete',
                isDestructive: true,
              );
              if (confirmed) {
                await appState.deleteTask(task.id);
              }
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(BuildContext context, String label, TaskStatus status) {
    final selected = task.status == status;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      selected: selected,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      onSelected: (_) => context.read<AppState>().updateTaskStatus(task.id, status),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  final TaskPriority priority;
  const _PriorityBadge({required this.priority});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (priority) {
      TaskPriority.high => ('High', Colors.redAccent),
      TaskPriority.medium => ('Medium', Colors.orange),
      TaskPriority.low => ('Low', Colors.green),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    );
  }
}

class _TaskFormSheet extends StatefulWidget {
  final CareTask? existing;
  const _TaskFormSheet({this.existing});

  @override
  State<_TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends State<_TaskFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late DateTime _dueDate;
  late TimeOfDay _dueTime;
  late String _assignee;
  late TaskPriority _priority;
  late TaskStatus _status;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final t = widget.existing;
    _titleCtrl = TextEditingController(text: t?.title ?? '');
    _descCtrl = TextEditingController(text: t?.description ?? '');
    _dueDate = t?.dueDateTime ?? DateTime.now().add(const Duration(hours: 6));
    _dueTime = TimeOfDay.fromDateTime(_dueDate);
    _assignee = t?.assignee ?? AppState.familyMembers.first;
    _priority = t?.priority ?? TaskPriority.medium;
    _status = t?.status ?? TaskStatus.pending;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now().subtract(const Duration(days: 7)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _dueTime);
    if (picked != null) setState(() => _dueTime = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final combined = DateTime(_dueDate.year, _dueDate.month, _dueDate.day, _dueTime.hour, _dueTime.minute);
    final now = DateTime.now();
    final task = CareTask(
      id: widget.existing?.id ?? 'task_${now.microsecondsSinceEpoch}',
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      dueDateTime: combined,
      assignee: _assignee,
      status: _status,
      priority: _priority,
      createdAt: widget.existing?.createdAt ?? now,
      updatedAt: now,
    );
    await context.read<AppState>().addOrUpdateTask(task);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.md + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.existing == null ? 'New Care Task' : 'Edit Care Task', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _titleCtrl,
                label: 'Task Title',
                hint: 'e.g. Pick up prescriptions',
                validator: (v) => v == null || v.trim().isEmpty ? 'Please enter a task title.' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(controller: _descCtrl, label: 'Description (optional)', maxLines: 2),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: _assignee,
                decoration: const InputDecoration(labelText: 'Assigned To'),
                items: AppState.familyMembers.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                onChanged: (v) { if (v != null) setState(() => _assignee = v); },
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<TaskPriority>(
                initialValue: _priority,
                decoration: const InputDecoration(labelText: 'Priority'),
                items: const [
                  DropdownMenuItem(value: TaskPriority.low, child: Text('Low')),
                  DropdownMenuItem(value: TaskPriority.medium, child: Text('Medium')),
                  DropdownMenuItem(value: TaskPriority.high, child: Text('High')),
                ],
                onChanged: (v) { if (v != null) setState(() => _priority = v); },
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<TaskStatus>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: TaskStatus.pending, child: Text('Pending')),
                  DropdownMenuItem(value: TaskStatus.inProgress, child: Text('In Progress')),
                  DropdownMenuItem(value: TaskStatus.completed, child: Text('Completed')),
                ],
                onChanged: (v) { if (v != null) setState(() => _status = v); },
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(DateFormat('MMM d').format(_dueDate)),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickTime,
                      icon: const Icon(Icons.schedule_outlined),
                      label: Text(_dueTime.format(context)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(label: 'Save Task', onPressed: _save, isLoading: _saving),
            ],
          ),
        ),
      ),
    );
  }
}
