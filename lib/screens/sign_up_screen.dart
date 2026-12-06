import 'package:flutter/material.dart';

import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import 'login_screen.dart';
import 'auth_gate.dart';
import '../services/auth_service.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});
  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _email = TextEditingController(),
      _password = TextEditingController(),
      _confirmation = TextEditingController();
  bool _hidePassword = true, _hideConfirmation = true, _agreed = false;
  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirmation]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _busy = false;
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreed) {
      previewMessage(context, 'Please accept the terms to continue.');
      return;
    }
    if (_busy) return;
    final auth = AuthScope.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await auth.signUp(_name.text.trim(), _email.text.trim(), _password.text);
      if (!mounted) return;
      _password.clear();
      _confirmation.clear();
      openAuthenticatedApp(context);
    } on AuthFailure catch (e) {
      if (mounted) previewMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _policy(String title) => showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: const Text(
        'Your email and password are sent securely to Firebase Authentication to create your account. ANDAZ does not store your password. The store privacy policy and terms must be published before launch.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Close'),
        ),
      ],
    ),
  );
  Widget _passwordField(
    TextEditingController c,
    bool hidden,
    VoidCallback toggle, {
    bool confirm = false,
  }) => TextFormField(
    controller: c,
    obscureText: hidden,
    onChanged: confirm ? null : (_) => setState(() {}),
    decoration: InputDecoration(
      hintText: confirm ? 'Re-enter password' : 'Create a password',
      prefixIcon: const Icon(Icons.lock_outline),
      suffixIcon: IconButton(
        tooltip: confirm ? 'Show confirmation' : 'Show password',
        onPressed: toggle,
        icon: Icon(
          hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
      ),
    ),
    validator: (v) => confirm
        ? (v == _password.text ? null : 'Passwords do not match')
        : ((v?.trim().length ?? 0) >= 8 ? null : 'Use at least 8 characters'),
  );
  @override
  Widget build(BuildContext context) {
    final strength = (_password.text.length / 4).floor().clamp(0, 4);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const EditorialHeading('Create account', size: 38),
                    const SizedBox(height: 10),
                    const Text(
                      'Join ANDAZ. Discover your everyday style.',
                      style: TextStyle(fontSize: 13, color: AndazColors.muted),
                    ),
                    const SizedBox(height: 12),
                    const ReferenceLabel('Full name'),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        hintText: 'Your full name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) => (v?.trim().length ?? 0) >= 2
                          ? null
                          : 'Please enter your name',
                    ),
                    const ReferenceLabel('Email address'),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        hintText: 'you@example.com',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                      validator: (v) =>
                          RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                              .hasMatch(v?.trim() ?? '')
                          ? null
                          : 'Please enter a valid email',
                    ),
                    const ReferenceLabel('Password'),
                    _passwordField(
                      _password,
                      _hidePassword,
                      () => setState(() => _hidePassword = !_hidePassword),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: List.generate(
                        4,
                        (i) => Expanded(
                          child: Container(
                            margin: EdgeInsets.only(right: i == 3 ? 0 : 5),
                            height: 3,
                            decoration: BoxDecoration(
                              color: i < strength
                                  ? AndazColors.bronze
                                  : AndazColors.line,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      strength == 4
                          ? 'Strong length · Keep your password unique'
                          : 'Use at least 8 characters',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AndazColors.muted,
                      ),
                    ),
                    const ReferenceLabel('Confirm password'),
                    _passwordField(
                      _confirmation,
                      _hideConfirmation,
                      () => setState(
                        () => _hideConfirmation = !_hideConfirmation,
                      ),
                      confirm: true,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: _agreed,
                          onChanged: (v) => setState(() => _agreed = v!),
                        ),
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text(
                                'I agree to the ',
                                style: TextStyle(fontSize: 11),
                              ),
                              TextButton(
                                onPressed: () => _policy('Terms of service'),
                                child: const Text(
                                  'Terms',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),
                              const Text('and', style: TextStyle(fontSize: 11)),
                              TextButton(
                                onPressed: () => _policy('Privacy policy'),
                                child: const Text(
                                  'Privacy policy',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: _busy ? null : _submit,
                      child: Text(
                        _busy ? 'Creating account...' : 'Create account',
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Already have an account?',
                          style: TextStyle(
                            fontSize: 12,
                            color: AndazColors.muted,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            } else {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => const LoginScreen(),
                                ),
                              );
                            }
                          },
                          child: const Text('Login'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
