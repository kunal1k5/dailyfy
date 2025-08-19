import 'dart:async';
import 'package:dailyfy/models/task_model.dart';
import 'package:dailyfy/widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class AddTaskScreen extends StatefulWidget {
  const AddTaskScreen({super.key});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _category = TextEditingController(text: 'Work');

  DateTime? _dueAt;
  TaskPriority _priority = TaskPriority.medium;

  // Optional time window
  bool _hasWindow = false;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  // Optional timer
  bool _hasTimer = false;
  int _hours = 0;
  int _minutes = 30;
  Timer? _ticker;
  Duration _remaining = Duration.zero;
  bool _timerRunning = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _category.dispose();
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      initialDate: _dueAt ?? now,
    );
    if (date == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: _dueAt != null ? TimeOfDay.fromDateTime(_dueAt!) : TimeOfDay.now(),
    );
    if (time == null) return;
    setState(() {
      _dueAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _pickStartTime() async {
    final t = await showTimePicker(context: context, initialTime: _startTime ?? TimeOfDay.now());
    if (t == null) return;
    setState(() => _startTime = t);
  }

  Future<void> _pickEndTime() async {
    final t = await showTimePicker(context: context, initialTime: _endTime ?? TimeOfDay.now());
    if (t == null) return;
    setState(() => _endTime = t);
  }

  DateTime _combine(DateTime base, TimeOfDay tod) => DateTime(base.year, base.month, base.day, tod.hour, tod.minute);
  String _fmtTod(TimeOfDay? t) {
    if (t == null) return '--:--';
    final dt = DateTime(0, 1, 1, t.hour, t.minute);
    return DateFormat('h:mm a').format(dt);
  }

  void _startTimer() {
    final total = Duration(hours: _hours, minutes: _minutes);
    if (total.inSeconds <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Set a duration first')));
      return;
    }
    if (_remaining.inSeconds <= 0 || _remaining > total) {
      _remaining = total;
    }
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining.inSeconds <= 1) {
        _ticker?.cancel();
        setState(() {
          _remaining = Duration.zero;
          _timerRunning = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Timer finished')));
      } else {
        setState(() => _remaining -= const Duration(seconds: 1));
      }
    });
    setState(() => _timerRunning = true);
  }

  void _pauseTimer() {
    _ticker?.cancel();
    setState(() => _timerRunning = false);
  }

  void _resetTimer() {
    _ticker?.cancel();
    setState(() {
      _timerRunning = false;
      _remaining = Duration.zero;
    });
  }

  String _fmtDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${h.toString().padLeft(2, '0')}:$m:$s';
  }

  void _save() {
    if (!_form.currentState!.validate()) return;

    DateTime? windowStart;
    DateTime? windowEnd;
    if (_hasWindow) {
      if (_startTime == null || _endTime == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pick both start and end time')));
        return;
      }
      final base = _dueAt ?? DateTime.now();
      windowStart = _combine(base, _startTime!);
      windowEnd = _combine(base, _endTime!);
      if (!windowEnd.isAfter(windowStart)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('End time must be after start time')));
        return;
      }
    }

    int? timerMinutes;
    if (_hasTimer) {
      final totalMin = _hours * 60 + _minutes;
      if (totalMin > 0) timerMinutes = totalMin;
    }

    final due = _dueAt ?? DateTime.now().add(const Duration(hours: 2));
    final task = Task(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: _title.text.trim(),
      description: _desc.text.trim(),
      category: _category.text.trim().isEmpty ? 'General' : _category.text.trim(),
      dueAt: due,
      priority: _priority,
      windowStart: windowStart,
      windowEnd: windowEnd,
      timerMinutes: timerMinutes,
    );

    context.read<TaskProvider>().addTask(task);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final dueLabel = _dueAt == null ? 'Pick date & time' : DateFormat('EEE, d MMM • h:mm a').format(_dueAt!);

    return Scaffold(
      appBar: AppBar(title: const Text('Add Task')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(controller: _title, label: 'Title', icon: Icons.title, validator: (v) => (v == null || v.trim().isEmpty) ? 'Title required' : null),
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
                    hintText: dueLabel,
                  ),
                ),
                const SizedBox(height: 16),
                SwitchListTile.adaptive(
                  value: _hasWindow,
                  onChanged: (v) => setState(() => _hasWindow = v),
                  title: const Text('Time window (optional)'),
                  subtitle: const Text('Set a time range to complete the task'),
                  secondary: const Icon(Icons.schedule),
                  contentPadding: EdgeInsets.zero,
                ),
                if (_hasWindow)
                  Row(
                    children: [
                      Expanded(child: OutlinedButton.icon(onPressed: _pickStartTime, icon: const Icon(Icons.play_circle_outline), label: Text('Start: ${_fmtTod(_startTime)}'))),
                      const SizedBox(width: 8),
                      Expanded(child: OutlinedButton.icon(onPressed: _pickEndTime, icon: const Icon(Icons.stop_circle_outlined), label: Text('End: ${_fmtTod(_endTime)}'))),
                    ],
                  ),
                const SizedBox(height: 16),
                SwitchListTile.adaptive(
                  value: _hasTimer,
                  onChanged: (v) {
                    setState(() {
                      _hasTimer = v;
                      if (!v) _resetTimer();
                    });
                  },
                  title: const Text('Timer (optional)'),
                  subtitle: const Text('Add a focus timer for this task'),
                  secondary: const Icon(Icons.timer_outlined),
                  contentPadding: EdgeInsets.zero,
                ),
                if (_hasTimer)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          SizedBox(
                            width: 160,
                            child: InputDecorator(
                              decoration: const InputDecoration(labelText: 'Hours', border: OutlineInputBorder()),
                              child: DropdownButton<int>(
                                value: _hours,
                                isExpanded: true,
                                underline: const SizedBox(),
                                items: List.generate(13, (i) => i).map((h) => DropdownMenuItem(value: h, child: Text('$h'))).toList(),
                                onChanged: _timerRunning ? null : (v) => setState(() => _hours = v ?? 0),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 160,
                            child: InputDecorator(
                              decoration: const InputDecoration(labelText: 'Minutes', border: OutlineInputBorder()),
                              child: DropdownButton<int>(
                                value: _minutes,
                                isExpanded: true,
                                underline: const SizedBox(),
                                items: const [0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55].map((m) => DropdownMenuItem(value: m, child: Text('$m'))).toList(),
                                onChanged: _timerRunning ? null : (v) => setState(() => _minutes = v ?? 0),
                              ),
                            ),
                          ),
                          if (_remaining > Duration.zero || _timerRunning)
                            Chip(label: Text('Remaining: ${_fmtDuration(_remaining)}'), avatar: const Icon(Icons.hourglass_bottom, size: 18)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: FilledButton.icon(onPressed: _timerRunning ? _pauseTimer : _startTimer, icon: Icon(_timerRunning ? Icons.pause : Icons.play_arrow), label: Text(_timerRunning ? 'Pause' : 'Start'))),
                          const SizedBox(width: 8),
                          Expanded(child: OutlinedButton.icon(onPressed: _resetTimer, icon: const Icon(Icons.replay), label: const Text('Reset'))),
                        ],
                      ),
                    ],
                  ),
                const SizedBox(height: 20),
                PrimaryButton(label: 'Save Task', onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}