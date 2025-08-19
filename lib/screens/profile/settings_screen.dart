import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:dailyfy/models/task_model.dart';
import 'package:dailyfy/screens/notifications/notification_service.dart';
import 'package:dailyfy/screens/notifications/notifications_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifications = true; // UI-only
  bool _vibrate = false;      // UI-only

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          SwitchListTile(
            value: app.themeMode == ThemeMode.dark,
            onChanged: (v) => context.read<AppState>().toggleDark(v),
            title: const Text('Dark Mode'),
            secondary: const Icon(Icons.dark_mode_outlined),
          ),

          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Notification Center'),
            subtitle: const Text('Manage, test and view scheduled notifications'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
          ),

          SwitchListTile(
            value: NotificationService.instance.enabled,
            onChanged: (v) {
              setState(() => NotificationService.instance.setEnabled(v));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(v ? 'Notifications enabled' : 'Notifications disabled')),
              );
            },
            title: const Text('Enable notifications'),
            secondary: const Icon(Icons.notifications_active_outlined),
          ),
          ListTile(
            leading: const Icon(Icons.notification_important_outlined),
            title: const Text('Test notification'),
            onTap: () => NotificationService.instance.showInstant(
              title: 'Dailyfy',
              body: 'This is a test notification',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: const Text('Schedule daily 9 PM reminder'),
            onTap: () async {
              await NotificationService.instance.scheduleDailyPendingReminder(hour: 21, minute: 0);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Daily reminder scheduled at 9 PM')),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.cancel_schedule_send),
            title: const Text('Cancel daily reminder'),
            onTap: () async {
              await NotificationService.instance.cancelDailyPendingReminder();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Daily reminder cancelled')),
              );
            },
          ),

          const Divider(height: 1),
          SwitchListTile(
            value: _notifications,
            onChanged: (v) => setState(() => _notifications = v),
            title: const Text('Notifications (UI only)'),
            secondary: const Icon(Icons.notifications_none),
          ),
          SwitchListTile(
            value: _vibrate,
            onChanged: (v) => setState(() => _vibrate = v),
            title: const Text('Vibration (UI only)'),
            secondary: const Icon(Icons.vibration_outlined),
          ),

          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.refresh),
            title: const Text('Reset demo data'),
            subtitle: const Text('Clears and seeds a few sample tasks'),
            onTap: () async {
              await context.read<TaskProvider>().seedDemoData(reset: true);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Demo data re-seeded')),
              );
            },
          ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log out'),
            onTap: () async {
              await context.read<AppState>().signOut();
              if (!mounted) return;
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}