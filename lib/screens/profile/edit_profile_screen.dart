import 'package:dailyfy/models/task_model.dart';
import 'package:dailyfy/widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _bio = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = context.read<AppState>().user;
    _name.text = user.name;
    _email.text = user.email;
    _bio.text = user.bio;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await context.read<AppState>().updateProfile(name: _name.text.trim(), email: _email.text.trim(), bio: _bio.text.trim());
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _form,
            child: Column(
              children: [
                AppTextField(controller: _name, label: 'Full name', icon: Icons.person, validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _email,
                  label: 'Email',
                  icon: Icons.email,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    if (!v.contains('@')) return 'Enter valid email';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                AppTextField(controller: _bio, label: 'Bio', icon: Icons.info_outline, maxLines: 3),
                const SizedBox(height: 20),
                PrimaryButton(label: 'Save', onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}