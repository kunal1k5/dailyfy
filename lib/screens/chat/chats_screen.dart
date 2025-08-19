import 'package:dailyfy/models/chat_models.dart';
import 'package:dailyfy/screens/chat/add_friend_screen.dart';
import 'package:dailyfy/screens/chat/chat_room_screen.dart';
import 'package:dailyfy/screens/chat/create_group_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  Color _avatarColor(int seed) =>
      HSVColor.fromAHSV(1, seed.toDouble(), .55, .85).toColor();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Chat'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Chats', icon: Icon(Icons.chat_bubble_outline)),
              Tab(text: 'Friends', icon: Icon(Icons.group_outlined)),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _ChatsTab(),
            _FriendsTab(),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            // Quick action: Add friend
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AddFriendScreen()),
            );
          },
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('Add Friend'),
        ),
      ),
    );
  }
}

class _ChatsTab extends StatelessWidget {
  const _ChatsTab();

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    final threads = chat.threads;

    if (threads.isEmpty) {
      return Center(
        child: Text(
          'No chats yet.\nStart by adding a friend.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: threads.length,
      separatorBuilder: (_, __) => const SizedBox(height: 6),
      itemBuilder: (context, i) {
        final t = threads[i];
        String subtitle = 'No messages';
        if (t.lastMessage != null) {
          final isMe = t.lastMessage!.senderId == chat.myId;
          subtitle = '${isMe ? "You: " : ""}${t.lastMessage!.text}';
        }

        // For direct chat, show other member thumb and name
        Widget leading;
        String title;
        if (t.type == ThreadType.direct) {
          final otherId = t.memberIds.firstWhere((id) => id != chat.myId);
          final fr = chat.friendById(otherId);
          title = fr?.name ?? t.title;
          leading = CircleAvatar(
            backgroundColor:
            HSVColor.fromAHSV(1, (fr?.avatarSeed ?? 0).toDouble(), .55, .85)
                .toColor(),
            child: Text(
              (fr?.name ?? 'C')[0].toUpperCase(),
              style: const TextStyle(color: Colors.white),
            ),
          );
        } else {
          title = t.title;
          leading = const CircleAvatar(
            child: Icon(Icons.groups),
          );
        }

        return ListTile(
          leading: leading,
          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: t.lastMessage == null
              ? null
              : Text(
            _formatTime(t.lastMessage!.sentAt),
            style: Theme.of(context).textTheme.labelSmall,
          ),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ChatRoomScreen(threadId: t.id)),
            );
          },
        );
      },
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    if (dt.day == now.day && dt.month == now.month && dt.year == now.year) {
      final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final m = dt.minute.toString().padLeft(2, '0');
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      return '$h:$m $ampm';
    }
    return '${dt.day}/${dt.month}/${dt.year}';
    // For simplicity; you can use intl for better formatting
  }
}

class _FriendsTab extends StatelessWidget {
  const _FriendsTab();

  Color _avatarColor(int seed) =>
      HSVColor.fromAHSV(1, seed.toDouble(), .55, .85).toColor();

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    final friends = chat.friends;

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AddFriendScreen()),
                  );
                },
                icon: const Icon(Icons.person_add_alt),
                label: const Text('Add Friend'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CreateGroupScreen()),
                  );
                },
                icon: const Icon(Icons.group_add),
                label: const Text('New Group'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (friends.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('No friends yet. Add some to start chatting!',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
          )
        else
          ...friends.map((f) => Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: _avatarColor(f.avatarSeed),
                child: Text(
                  f.name.isNotEmpty ? f.name[0].toUpperCase() : '?',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              title: Text(f.name),
              subtitle: Text(f.email),
              trailing: FilledButton(
                onPressed: () {
                  final id = chat.startDirectChat(f.id);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ChatRoomScreen(threadId: id),
                    ),
                  );
                },
                child: const Text('Chat'),
              ),
            ),
          )),
        const SizedBox(height: 80),
      ],
    );
  }
}