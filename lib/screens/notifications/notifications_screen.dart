import 'package:flutter/material.dart';
import 'notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _enabled = NotificationService.instance.enabled;
  List<dynamic> _pending = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await NotificationService.instance.pendingNotifications();
    if (!mounted) return;
    setState(() => _pending = list);
  }

  Future<void> _cancelOne(int id) async {
    await NotificationService.instance.cancel(id);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Notification cancelled')));
  }

  Future<void> _cancelAll() async {
    await NotificationService.instance.cancelAll();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('All notifications cancelled')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Center'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            value: _enabled,
            onChanged: (v) {
              setState(() {
                _enabled = v;
                NotificationService.instance.setEnabled(v);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(v ? 'Notifications enabled' : 'Notifications disabled'),
                ),
              );
            },
            title: const Text('Enable notifications'),
            subtitle: const Text('Turn all notifications ON/OFF'),
            secondary: const Icon(Icons.notifications_active_outlined),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              ElevatedButton.icon(
                onPressed: () => NotificationService.instance.showInstant(
                  title: 'Dailyfy',
                  body: 'This is a test notification',
                ),
                icon: const Icon(Icons.notification_important_outlined),
                label: const Text('Test now'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  await NotificationService.instance
                      .scheduleDailyPendingReminder(hour: 21, minute: 0);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Daily reminder scheduled at 9 PM')),
                  );
                  _load();
                },
                icon: const Icon(Icons.schedule),
                label: const Text('Schedule daily 9 PM'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  await NotificationService.instance.cancelDailyPendingReminder();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Daily reminder cancelled')),
                  );
                  _load();
                },
                icon: const Icon(Icons.cancel_schedule_send),
                label: const Text('Cancel daily'),
              ),
              TextButton.icon(
                onPressed: _cancelAll,
                icon: const Icon(Icons.delete_sweep_outlined),
                label: const Text('Cancel all'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Scheduled notifications', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (_pending.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
              ),
              child: Row(
                children: [
                  Icon(Icons.inbox_outlined, color: Theme.of(context).hintColor),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('No pending notifications')),
                ],
              ),
            )
          else
            ..._pending.map((p) {
              final id = p.id as int;
              final title = (p.title ?? '') as String;
              final body = (p.body ?? '') as String;
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.notifications_none),
                  title: Text(title.isEmpty ? '(no title)' : title),
                  subtitle: Text(body.isEmpty ? '(no body)' : body),
                  trailing: IconButton(
                    tooltip: 'Cancel',
                    onPressed: () => _cancelOne(id),
                    icon: const Icon(Icons.close),
                  ),
                ),
              );
            }),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}