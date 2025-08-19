import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _fln = FlutterLocalNotificationsPlugin();
  bool _enabled = true; // master toggle

  // Channels
  static final AndroidNotificationChannel _taskChannel = AndroidNotificationChannel(
    'dailyfy_tasks',
    'Tasks',
    description: 'Task reminders and updates',
    importance: Importance.high,
  );

  static final AndroidNotificationChannel _chatChannel = AndroidNotificationChannel(
    'dailyfy_chat',
    'Chat & Friends',
    description: 'Chat and friend notifications',
    importance: Importance.high,
  );

  Future<void> init() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));

    final androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    final initSettings = InitializationSettings(android: androidInit, iOS: iosInit);
    await _fln.initialize(initSettings);

    if (Platform.isAndroid) {
      final android = _fln
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(_taskChannel);
      await android?.createNotificationChannel(_chatChannel);
      final allowed = await android?.areNotificationsEnabled();
      if (allowed == false) {
        await android?.requestNotificationsPermission();
      }
    }
  }

  bool get enabled => _enabled;
  void setEnabled(bool v) => _enabled = v;

  Future<void> showInstant({
    required String title,
    required String body,
    bool isChat = false,
  }) async {
    if (!_enabled) return;
    await _fln.show(
      DateTime.now().millisecondsSinceEpoch.remainder(1 << 31),
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          isChat ? _chatChannel.id : _taskChannel.id,
          isChat ? _chatChannel.name : _taskChannel.name,
          channelDescription:
          isChat ? _chatChannel.description : _taskChannel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  Future<void> _zoned({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required AndroidNotificationChannel channel,
  }) async {
    if (!_enabled) return;
    if (when.isBefore(DateTime.now())) return;

    await _fln.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(when, tz.local),
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidAllowWhileIdle: true,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> scheduleTaskStart({
    required String taskId,
    required String title,
    required DateTime when,
  }) async {
    await _zoned(
      id: _hash(taskId) + 10,
      title: 'Task start',
      body: 'Start: $title',
      when: when,
      channel: _taskChannel,
    );
  }

  Future<void> scheduleTaskDue({
    required String taskId,
    required String title,
    required DateTime when,
  }) async {
    await _zoned(
      id: _hash(taskId) + 11,
      title: 'Task due',
      body: 'Due now: $title',
      when: when,
      channel: _taskChannel,
    );
  }

  Future<void> cancelTaskReminders(String taskId) async {
    await _fln.cancel(_hash(taskId) + 10);
    await _fln.cancel(_hash(taskId) + 11);
  }

  Future<void> scheduleDailyPendingReminder({int hour = 21, int minute = 0}) async {
    if (!_enabled) return;
    final now = DateTime.now();
    var when = DateTime(now.year, now.month, now.day, hour, minute);
    if (when.isBefore(now)) when = when.add(const Duration(days: 1));

    await _fln.zonedSchedule(
      990001,
      'Dailyfy',
      'You still have pending tasks. Wrap up your day!',
      tz.TZDateTime.from(when, tz.local),
      NotificationDetails(
        android: AndroidNotificationDetails(
          _taskChannel.id,
          _taskChannel.name,
          channelDescription: _taskChannel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidAllowWhileIdle: true,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelDailyPendingReminder() async => _fln.cancel(990001);

  Future<void> notifyChat({
    required String from,
    required String text,
    String? threadTitle,
  }) async {
    await showInstant(
      title: threadTitle ?? 'New message from $from',
      body: text,
      isChat: true,
    );
  }

  Future<void> notifyFriendAdded(String name) async {
    await showInstant(
      title: 'Friend added',
      body: '$name is now in your friends list',
      isChat: true,
    );
  }

  Future<List<PendingNotificationRequest>> pendingNotifications() async {
    return _fln.pendingNotificationRequests();
  }

  Future<void> cancel(int id) async => _fln.cancel(id);
  Future<void> cancelAll() async => _fln.cancelAll();

  int _hash(String s) => s.hashCode & 0x7fffffff;
}