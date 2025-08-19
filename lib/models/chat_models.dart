import 'dart:collection';
import 'dart:math';
import 'package:flutter/material.dart';

enum ThreadType { direct, group }

class UserContact {
  final String id;
  String name;
  String email;
  int avatarSeed;
  bool isOnline;

  UserContact({
    required this.id,
    required this.name,
    required this.email,
    int? avatarSeed,
    this.isOnline = false,
  }) : avatarSeed = avatarSeed ?? Random().nextInt(360);
}

class Message {
  final String id;
  final String senderId; // 'me' ya koi friendId
  final String text;
  final DateTime sentAt;

  Message({
    required this.id,
    required this.senderId,
    required this.text,
    required this.sentAt,
  });
}

class ChatThread {
  final String id;
  final ThreadType type;
  String title; // group ke liye; direct me UI me friend ka naam dikhate hain
  final List<String> memberIds; // includes 'me' + others
  final List<Message> messages;

  ChatThread({
    required this.id,
    required this.type,
    required this.title,
    required this.memberIds,
    List<Message>? messages,
  }) : messages = messages ?? [];

  Message? get lastMessage => messages.isEmpty ? null : messages.last;
}

class ChatProvider extends ChangeNotifier {
  final String myId = 'me';

  final List<UserContact> _friends = [];
  final List<ChatThread> _threads = [];

  UnmodifiableListView<UserContact> get friends => UnmodifiableListView(_friends);
  UnmodifiableListView<ChatThread> get threads =>
      UnmodifiableListView(_threads..sort((a, b) {
        final at = a.lastMessage?.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bt = b.lastMessage?.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bt.compareTo(at);
      }));

  UserContact? friendById(String id) {
    try {
      return _friends.firstWhere((f) => f.id == id);
    } catch (_) {
      return null;
    }
  }

  ChatThread? threadById(String id) {
    try {
      return _threads.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  // Add friend
  String addFriend({required String name, required String email}) {
    final id = 'u_${DateTime.now().microsecondsSinceEpoch}';
    _friends.add(UserContact(id: id, name: name, email: email, isOnline: Random().nextBool()));
    notifyListeners();
    return id;
  }

  // Start or get direct chat
  String startDirectChat(String friendId) {
    final existing = _threads.where((t) =>
    t.type == ThreadType.direct &&
        t.memberIds.toSet().containsAll([myId, friendId]) &&
        t.memberIds.length == 2
    );
    if (existing.isNotEmpty) return existing.first.id;

    final friend = friendById(friendId);
    final id = 'd_${DateTime.now().microsecondsSinceEpoch}';
    _threads.add(ChatThread(
      id: id,
      type: ThreadType.direct,
      title: friend?.name ?? 'Chat',
      memberIds: [myId, friendId],
    ));
    notifyListeners();
    return id;
  }

  // Create group chat
  String createGroup({required String title, required List<String> memberIds}) {
    final members = {myId, ...memberIds}.toList();
    final id = 'g_${DateTime.now().microsecondsSinceEpoch}';
    _threads.add(ChatThread(
      id: id,
      type: ThreadType.group,
      title: title,
      memberIds: members,
    ));
    notifyListeners();
    return id;
  }

  // Send message
  void sendMessage({required String threadId, required String text, String? senderId}) {
    final t = threadById(threadId);
    if (t == null) return;
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    t.messages.add(Message(
      id: 'm_${DateTime.now().microsecondsSinceEpoch}',
      senderId: senderId ?? myId,
      text: trimmed,
      sentAt: DateTime.now(),
    ));
    notifyListeners();
  }

  // Seed demo friends/chats
  void seedDemo() {
    if (_friends.isNotEmpty || _threads.isNotEmpty) return;
    final aId = addFriend(name: 'Aarav Sharma', email: 'aarav@example.com');
    final pId = addFriend(name: 'Priya Verma', email: 'priya@example.com');
    final rId = addFriend(name: 'Rahul Singh', email: 'rahul@example.com');

    final d1 = startDirectChat(aId);
    sendMessage(threadId: d1, senderId: aId, text: 'Hey! How’s your day?');
    sendMessage(threadId: d1, text: 'All good! Working on Dailyfy 😊');

    final d2 = startDirectChat(pId);
    sendMessage(threadId: d2, text: 'Hi Priya!');
    sendMessage(threadId: d2, senderId: pId, text: 'Hello! What’s up?');

    final g1 = createGroup(title: 'Study Group', memberIds: [aId, pId, rId]);
    sendMessage(threadId: g1, senderId: aId, text: 'Meeting at 7 PM?');
    sendMessage(threadId: g1, senderId: pId, text: 'Works for me!');
    sendMessage(threadId: g1, text: 'Great, see you all.');
  }
}