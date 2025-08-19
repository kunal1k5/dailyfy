import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Firebase
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum TaskPriority { low, medium, high }

class Task {
  final String id;
  String title;
  String description;
  String category;
  DateTime dueAt;
  bool isDone;
  TaskPriority priority;

  // Optional time window + timer
  DateTime? windowStart;
  DateTime? windowEnd;
  int? timerMinutes;

  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.dueAt,
    this.isDone = false,
    this.priority = TaskPriority.medium,
    this.windowStart,
    this.windowEnd,
    this.timerMinutes,
  });

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'title': title,
      'description': description,
      'category': category,
      'dueAt': Timestamp.fromDate(dueAt),
      'isDone': isDone,
      'priority': priority.name,
      'timerMinutes': timerMinutes,
      'windowStart': windowStart != null ? Timestamp.fromDate(windowStart!) : null,
      'windowEnd': windowEnd != null ? Timestamp.fromDate(windowEnd!) : null,
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    };
    map.removeWhere((k, v) => v == null);
    return map;
  }

  static Task fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Task(
      id: doc.id,
      title: d['title'] ?? '',
      description: d['description'] ?? '',
      category: d['category'] ?? 'General',
      dueAt: (d['dueAt'] as Timestamp).toDate(),
      isDone: d['isDone'] ?? false,
      priority: TaskPriority.values.firstWhere(
            (p) => p.name == (d['priority'] ?? 'medium'),
        orElse: () => TaskPriority.medium,
      ),
      windowStart: d['windowStart'] != null ? (d['windowStart'] as Timestamp).toDate() : null,
      windowEnd: d['windowEnd'] != null ? (d['windowEnd'] as Timestamp).toDate() : null,
      timerMinutes: d['timerMinutes'],
    );
  }

  Task copyWith({
    String? title,
    String? description,
    String? category,
    DateTime? dueAt,
    bool? isDone,
    TaskPriority? priority,
    DateTime? windowStart,
    DateTime? windowEnd,
    int? timerMinutes,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      dueAt: dueAt ?? this.dueAt,
      isDone: isDone ?? this.isDone,
      priority: priority ?? this.priority,
      windowStart: windowStart ?? this.windowStart,
      windowEnd: windowEnd ?? this.windowEnd,
      timerMinutes: timerMinutes ?? this.timerMinutes,
    );
  }
}

class UserProfile {
  String name;
  String email;
  String bio;
  int avatarSeed;

  UserProfile({
    required this.name,
    required this.email,
    this.bio = '',
    int? avatarSeed,
  }) : avatarSeed = avatarSeed ?? Random().nextInt(360);
}

// Firebase Auth based AppState
class AppState extends ChangeNotifier {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  UserProfile _user = UserProfile(name: 'Guest', email: '');
  bool _isLoggedIn = false;
  ThemeMode _themeMode = ThemeMode.system;

  AppState() {
    _auth.authStateChanges().listen(_onAuthChanged);
  }

  bool get isLoggedIn => _isLoggedIn;
  ThemeMode get themeMode => _themeMode;
  UserProfile get user => _user;

  void _onAuthChanged(User? u) async {
    if (u == null) {
      _isLoggedIn = false;
      _user = UserProfile(name: 'Guest', email: '');
      notifyListeners();
      return;
    }
    _isLoggedIn = true;
    _user = UserProfile(
      name: u.displayName ?? (u.email?.split('@').first ?? 'User'),
      email: u.email ?? '',
      avatarSeed: _user.avatarSeed,
    );
    notifyListeners();

    final doc = _db.collection('users').doc(u.uid);
    final snap = await doc.get();
    if (!snap.exists) {
      await doc.set({
        'name': _user.name,
        'email': _user.email,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<String?> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          return 'No account found with this email.';
        case 'wrong-password':
          return 'Incorrect password.';
        case 'invalid-credential':
          return 'Invalid email/password.';
        case 'network-request-failed':
          return 'Network error. Check internet.';
        case 'too-many-requests':
          return 'Too many attempts. Try later.';
        default:
          return e.message ?? 'Sign-in failed';
      }
    } catch (_) {
      return 'Login failed. Try again.';
    }
  }

  Future<String?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      await cred.user?.updateDisplayName(name);
      await _db.collection('users').doc(cred.user!.uid).set({
        'name': name,
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Sign-up failed';
    } catch (_) {
      return 'Sign-up failed. Try again.';
    }
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> updateProfile({String? name, String? email, String? bio}) async {
    final u = _auth.currentUser;
    if (u != null && name != null && name.trim().isNotEmpty) {
      await u.updateDisplayName(name.trim());
    }
    if (u != null) {
      await _db.collection('users').doc(u.uid).set({
        if (name != null) 'name': name.trim(),
        if (email != null) 'email': email.trim(),
        if (bio != null) 'bio': bio.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    _user.name = name ?? _user.name;
    _user.email = email ?? _user.email;
    _user.bio = bio ?? _user.bio;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }

  void toggleDark(bool value) {
    _themeMode = value ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }
}

// Firestore-backed TaskProvider
class TaskProvider extends ChangeNotifier {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  final List<Task> _tasks = [];
  UnmodifiableListView<Task> get allTasks => UnmodifiableListView(_tasks);

  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _tasksSub;

  TaskProvider() {
    _authSub = _auth.authStateChanges().listen((user) {
      _tasksSub?.cancel();
      _tasks.clear();
      notifyListeners();

      if (user != null) {
        _tasksSub = _db
            .collection('users')
            .doc(user.uid)
            .collection('tasks')
            .orderBy('dueAt')
            .snapshots()
            .listen((snap) {
          _tasks
            ..clear()
            ..addAll(snap.docs.map(Task.fromDoc));
          notifyListeners();
        });
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _tasksSub?.cancel();
    super.dispose();
  }

  CollectionReference<Map<String, dynamic>>? _col() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _db.collection('users').doc(uid).collection('tasks');
  }

  Future<void> addTask(Task task) async {
    final c = _col();
    if (c == null) return;
    await c.add(task.toMap());
  }

  Future<void> updateTask(Task updated) async {
    final c = _col();
    if (c == null) return;
    await c.doc(updated.id).set(updated.toMap(), SetOptions(merge: true));
  }

  Future<void> toggleDone(String id, bool value) async {
    final c = _col();
    if (c == null) return;
    await c.doc(id).set({'isDone': value, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
  }

  Future<void> deleteTask(String id) async {
    final c = _col();
    if (c == null) return;
    await c.doc(id).delete();
  }

  Task? getById(String id) {
    try {
      return _tasks.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  // Helpers + stats
  DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
  DateTime _endOfDay(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59, 59);
  DateTime _startOfWeek(DateTime d) {
    final diff = d.weekday - DateTime.monday;
    return _startOfDay(d.subtract(Duration(days: diff)));
  }
  DateTime _endOfWeek(DateTime d) {
    final start = _startOfWeek(d);
    return _endOfDay(start.add(const Duration(days: 6)));
  }
  DateTime _startOfMonth(DateTime d) => DateTime(d.year, d.month, 1);
  DateTime _endOfMonth(DateTime d) {
    final startNext = (d.month == 12) ? DateTime(d.year + 1, 1, 1) : DateTime(d.year, d.month + 1, 1);
    return _endOfDay(startNext.subtract(const Duration(days: 1)));
  }

  List<Task> tasksForDate(DateTime date) {
    final s = _startOfDay(date);
    final e = _endOfDay(date);
    return _tasks
        .where((t) => t.dueAt.isAfter(s.subtract(const Duration(microseconds: 1))) && t.dueAt.isBefore(e.add(const Duration(microseconds: 1))))
        .toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
  }

  List<Task> tasksForRange(DateTime start, DateTime end) {
    return _tasks
        .where((t) => t.dueAt.isAfter(start.subtract(const Duration(microseconds: 1))) && t.dueAt.isBefore(end.add(const Duration(microseconds: 1))))
        .toList();
  }

  int get totalToday => tasksForDate(DateTime.now()).length;
  int get doneToday => tasksForDate(DateTime.now()).where((t) => t.isDone).length;
  int get totalThisWeek {
    final now = DateTime.now();
    return tasksForRange(_startOfWeek(now), _endOfWeek(now)).length;
  }
  int get doneThisWeek {
    final now = DateTime.now();
    return tasksForRange(_startOfWeek(now), _endOfWeek(now)).where((t) => t.isDone).length;
  }
  int get totalThisMonth {
    final now = DateTime.now();
    return tasksForRange(_startOfMonth(now), _endOfMonth(now)).length;
  }
  int get doneThisMonth {
    final now = DateTime.now();
    return tasksForRange(_startOfMonth(now), _endOfMonth(now)).where((t) => t.isDone).length;
  }

  List<Map<String, dynamic>> last7DaysCompletion() {
    final now = DateTime.now();
    final list = <Map<String, dynamic>>[];
    for (int i = 6; i >= 0; i--) {
      final day = _startOfDay(now.subtract(Duration(days: i)));
      final dayTasks = tasksForDate(day);
      final done = dayTasks.where((t) => t.isDone).length;
      list.add({'label': DateFormat('E').format(day), 'done': done, 'total': dayTasks.length});
    }
    return list;
  }

  // Seed demo data (Settings screen se call hoti)
  Future<void> seedDemoData({bool reset = false}) async {
    final col = _col();
    if (col == null) return;

    if (reset) {
      final snap = await col.get();
      final batch = _db.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }

    final now = DateTime.now();
    final demo = <Task>[
      Task(id: 'tmp', title: 'Plan today', description: 'Outline tasks', category: 'Work', dueAt: DateTime(now.year, now.month, now.day, 10), priority: TaskPriority.high),
      Task(id: 'tmp', title: 'Workout', description: '30 min cardio', category: 'Health', dueAt: DateTime(now.year, now.month, now.day, 18), priority: TaskPriority.medium),
      Task(id: 'tmp', title: 'Read 10 pages', description: 'Non-fiction', category: 'Personal', dueAt: now.add(const Duration(days: 1)), priority: TaskPriority.low),
    ];

    for (final t in demo) {
      await col.add(t.toMap());
    }
  }
}