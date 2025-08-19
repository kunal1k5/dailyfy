import 'package:dailyfy/models/task_model.dart';
import 'package:dailyfy/screens/main_screen.dart';
import 'package:dailyfy/widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;

    setState(() => _loading = true);
    String? err;
    try {
      err = await context.read<AppState>().register(
        name: _name.text.trim(),
        email: _email.text.trim(),
        password: _password.text.trim(),
      );
    } catch (_) {
      err = 'Unexpected error. Try again.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }

    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const MainScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _form,
              child: Column(
                children: [
                  AppTextField(controller: _name, label: 'Full name', icon: Icons.person, validator: (v) => (v == null || v.trim().length < 2) ? 'Enter valid name' : null),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _email,
                    label: 'Email',
                    icon: Icons.email,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Email required';
                      if (!v.contains('@')) return 'Enter valid email';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  AppTextField(controller: _password, label: 'Password', icon: Icons.lock, obscure: true, validator: (v) => (v == null || v.length < 6) ? 'Min 6 chars' : null),
                  const SizedBox(height: 20),
                  PrimaryButton(label: _loading ? 'Creating...' : 'Sign up', onPressed: _loading ? null : () { _submit(); }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}