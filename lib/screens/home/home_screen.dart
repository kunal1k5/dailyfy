import 'package:dailyfy/models/task_model.dart';
import 'package:dailyfy/screens/home/add_task_screen.dart';
import 'package:dailyfy/screens/home/task_detail_screen.dart';
import 'package:dailyfy/screens/notifications/notifications_screen.dart';
import 'package:dailyfy/widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final tasksProv = context.watch<TaskProvider>();
    final today = tasksProv.tasksForDate(DateTime.now());
    final dateStr = DateFormat('EEEE, d MMMM').format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hi, ${app.user.name.split(' ').first}'),
            Text(dateStr, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const AddTaskScreen())),
            icon: const Icon(Icons.add_task),
            tooltip: 'Add task',
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(
            children: [
              const SectionHeader(title: "Today's Tasks"),
              const SizedBox(height: 8),
              if (today.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/images/empty_state.png',
                        height: 120,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.inbox_outlined,
                          size: 48,
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text('No tasks for today', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text('Tap the + button to create your first task.', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                )
              else
                ...today.map(
                      (t) => TaskCard(
                    task: t,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: t.id)),
                      );
                    },
                    onToggle: (val) => context.read<TaskProvider>().toggleDone(t.id, val ?? false),
                  ),
                ),
              const SizedBox(height: 20),
              const SectionHeader(title: 'Upcoming'),
              const SizedBox(height: 8),
              ...context
                  .select<TaskProvider, List<Task>>(
                    (p) => p.allTasks
                    .where((t) => t.dueAt.isAfter(DateTime.now()) && !t.isDone)
                    .toList()
                  ..sort((a, b) => a.dueAt.compareTo(b.dueAt)),
              )
                  .take(5)
                  .map(
                    (t) => TaskCard(
                  task: t,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: t.id)),
                  ),
                  onToggle: (val) => context.read<TaskProvider>().toggleDone(t.id, val ?? false),
                ),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const AddTaskScreen())),
        icon: const Icon(Icons.add),
        label: const Text('Add Task'),
      ),
    );
  }
}