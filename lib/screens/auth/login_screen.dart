import 'package:dailyfy/models/task_model.dart';
import 'package:dailyfy/screens/auth/signup_screen.dart';
import 'package:dailyfy/screens/main_screen.dart';
import 'package:dailyfy/widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;

    setState(() => _loading = true);
    String? err;
    try {
      err = await context
          .read<AppState>()
          .signIn(email: _email.text.trim(), password: _password.text.trim())
          .timeout(const Duration(seconds: 15), onTimeout: () => 'Request timed out. Check internet.');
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
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const MainScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/images/logo_dailyfy.png',
                      height: 72,
                      errorBuilder: (_, __, ___) => Icon(Icons.image_not_supported_outlined, size: 48, color: Theme.of(context).hintColor),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Welcome to Dailyfy 👋', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text('Login to manage your daily routine seamlessly.', style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 24),
                  Form(
                    key: _form,
                    child: Column(
                      children: [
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
                        AppTextField(
                          controller: _password,
                          label: 'Password',
                          icon: Icons.lock,
                          obscure: true,
                          validator: (v) => (v == null || v.length < 6) ? 'Min 6 chars' : null,
                        ),
                        const SizedBox(height: 20),
                        PrimaryButton(label: _loading ? 'Please wait...' : 'Login', onPressed: _loading ? null : () { _submit(); }),
                        const SizedBox(height: 8),
                        SecondaryButton(
                          label: 'Create an account',
                          onPressed: _loading ? null : () {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SignUpScreen()));
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Tip: New users can sign up below.', style: Theme.of(context).textTheme.labelMedium),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}