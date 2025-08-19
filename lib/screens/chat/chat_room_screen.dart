import 'package:dailyfy/models/chat_models.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ChatRoomScreen extends StatefulWidget {
  final String threadId;
  const ChatRoomScreen({super.key, required this.threadId});

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _ctrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _send(ChatProvider chat) {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    chat.sendMessage(threadId: widget.threadId, text: text);
    _ctrl.clear();
    // scroll to bottom after frame
    Future.delayed(const Duration(milliseconds: 50), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    final t = chat.threadById(widget.threadId);

    if (t == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chat')),
        body: const Center(child: Text('Thread not found')),
      );
    }

    String title;
    if (t.type == ThreadType.group) {
      title = t.title;
    } else {
      final otherId = t.memberIds.firstWhere((id) => id != chat.myId);
      title = chat.friendById(otherId)?.name ?? 'Chat';
    }

    final messages = t.messages;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (t.type == ThreadType.group)
            IconButton(
              icon: const Icon(Icons.group),
              onPressed: () {},
              tooltip: 'Group info',
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              itemCount: messages.length,
              itemBuilder: (context, i) {
                final m = messages[i];
                final isMe = m.senderId == chat.myId;
                return Align(
                  alignment:
                  isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 12),
                      decoration: BoxDecoration(
                        color: isMe
                            ? Theme.of(context)
                            .colorScheme
                            .primary
                            .withOpacity(.15)
                            : Theme.of(context)
                            .colorScheme
                            .surfaceVariant
                            .withOpacity(.8),
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(12),
                          topRight: const Radius.circular(12),
                          bottomLeft:
                          Radius.circular(isMe ? 12 : 2), // tail-ish
                          bottomRight:
                          Radius.circular(isMe ? 2 : 12), // tail-ish
                        ),
                      ),
                      child: Text(
                        m.text,
                        style: TextStyle(
                          color: isMe
                              ? Theme.of(context).colorScheme.onPrimaryContainer
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _send(chat),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () => _send(chat),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}