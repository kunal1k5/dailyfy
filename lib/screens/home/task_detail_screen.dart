import 'package:dailyfy/models/task_model.dart';
import 'package:dailyfy/widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class TaskDetailScreen extends StatefulWidget {
  final String taskId;
  const TaskDetailScreen({super.key, required this.taskId});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  bool _editing = false;

  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _category = TextEditingController();
  DateTime? _dueAt;
  TaskPriority _priority = TaskPriority.medium;

  void _startEdit(Task t) {
    setState(() {
      _editing = true;
      _title.text = t.title;
      _desc.text = t.description;
      _category.text = t.category;
      _dueAt = t.dueAt;
      _priority = t.priority;
    });
  }

  Future<void> _pickDateTime() async {
    final initial = _dueAt ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime(DateTime.now().year + 3),
      initialDate: initial,
    );
    if (date == null) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
    if (time == null) return;
    setState(() {
      _dueAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _save(TaskProvider prov, Task t) async {
    final updated = t.copyWith(
      title: _title.text.trim().isEmpty ? t.title : _title.text.trim(),
      description: _desc.text.trim(),
      category: _category.text.trim().isEmpty ? t.category : _category.text.trim(),
      dueAt: _dueAt ?? t.dueAt,
      priority: _priority,
    );
    await prov.updateTask(updated);
    if (!mounted) return;
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<TaskProvider>();
    final task = prov.getById(widget.taskId);
    if (task == null) {
      return Scaffold(appBar: AppBar(title: const Text('Task Detail')), body: const Center(child: Text('Task not found')));
    }

    final dueStr = DateFormat('EEE, d MMM y • h:mm a').format(_editing ? (_dueAt ?? task.dueAt) : task.dueAt);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Detail'),
        actions: [
          if (!_editing) IconButton(icon: const Icon(Icons.edit), onPressed: () => _startEdit(task)),
          if (!_editing)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Delete task?'),
                    content: const Text('This action cannot be undone.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                      FilledButton(
                        onPressed: () async {
                          await context.read<TaskProvider>().deleteTask(task.id);
                          if (!mounted) return;
                          Navigator.pop(context);
                          Navigator.pop(context);
                        },
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: _editing
              ? Column(
            children: [
              AppTextField(controller: _title, label: 'Title', icon: Icons.title),
              const SizedBox(height: 12),
              AppTextField(controller: _desc, label: 'Description', icon: Icons.notes, maxLines: 3),
              const SizedBox(height: 12),
              AppTextField(controller: _category, label: 'Category', icon: Icons.category),
              const SizedBox(height: 12),
              DropdownButtonFormField<TaskPriority>(
                value: _priority,
                decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Priority'),
                items: TaskPriority.values.map((p) => DropdownMenuItem(value: p, child: Text(p.name.toUpperCase()))).toList(),
                onChanged: (v) => setState(() => _priority = v ?? TaskPriority.medium),
              ),
              const SizedBox(height: 12),
              TextFormField(
                readOnly: true,
                onTap: _pickDateTime,
                decoration: InputDecoration(
                  labelText: 'Due date & time',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.access_time),
                  hintText: dueStr,
                ),
              ),
              const SizedBox(height: 20),
              PrimaryButton(label: 'Save Changes', onPressed: () => _save(prov, task)),
              const SizedBox(height: 8),
              SecondaryButton(label: 'Cancel', onPressed: () => setState(() => _editing = false)),
            ],
          )
              : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(task.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Chip(label: Text(task.category)),
                  const SizedBox(width: 8),
                  Chip(label: Text(task.priority.name.toUpperCase()), avatar: Icon(Icons.flag, size: 16, color: priorityColor(task.priority, context))),
                ],
              ),
              const SizedBox(height: 12),
              Row(children: [const Icon(Icons.access_time), const SizedBox(width: 8), Text(dueStr)]),
              const SizedBox(height: 16),
              Text(task.description.isEmpty ? 'No description' : task.description),
              const SizedBox(height: 24),
              SwitchListTile(
                value: task.isDone,
                onChanged: (v) => context.read<TaskProvider>().toggleDone(task.id, v),
                title: const Text('Mark as done'),
                secondary: const Icon(Icons.check_circle_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}