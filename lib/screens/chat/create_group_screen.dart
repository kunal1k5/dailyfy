import 'package:dailyfy/models/chat_models.dart';
import 'package:dailyfy/screens/chat/chat_room_screen.dart';
import 'package:dailyfy/widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final Set<String> _selected = {};

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Color _avatarColor(int seed) =>
      HSVColor.fromAHSV(1, seed.toDouble(), .55, .85).toColor();

  void _create(ChatProvider chat) {
    if (!_form.currentState!.validate()) return;
    if (_selected.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least 2 members for a group')),
      );
      return;
    }
    final id = chat.createGroup(title: _title.text.trim(), memberIds: _selected.toList());
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => ChatRoomScreen(threadId: id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    final friends = chat.friends;

    return Scaffold(
      appBar: AppBar(title: const Text('New Group')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _form,
                child: AppTextField(
                  controller: _title,
                  label: 'Group name',
                  icon: Icons.groups,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: friends.length,
                itemBuilder: (context, i) {
                  final f = friends[i];
                  final sel = _selected.contains(f.id);
                  return CheckboxListTile(
                    value: sel,
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          _selected.add(f.id);
                        } else {
                          _selected.remove(f.id);
                        }
                      });
                    },
                    secondary: CircleAvatar(
                      backgroundColor: _avatarColor(f.avatarSeed),
                      child: Text(
                        f.name[0].toUpperCase(),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    title: Text(f.name),
                    subtitle: Text(f.email),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: PrimaryButton(
                label: 'Create Group',
                onPressed: () => _create(chat),
              ),
            ),
          ],
        ),
      ),
    );
  }
}