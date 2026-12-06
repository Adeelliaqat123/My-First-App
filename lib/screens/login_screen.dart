import 'package:flutter/material.dart';

import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import 'sign_up_screen.dart';
import 'auth_gate.dart';
import '../services/auth_service.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _hidePassword = true;
  bool _remember = true;
  bool _busy = false;
  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    final auth = AuthScope.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await auth.signIn(
        emailController.text.trim(),
        passwordController.text,
        remember: _remember,
      );
      if (!mounted) return;
      passwordController.clear();
      openAuthenticatedApp(context);
    } on AuthFailure catch (e) {
      if (mounted) previewMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            constraints.maxHeight < 500 ? 20 : 48,
            24,
            28,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: BrandLogo(compact: true),
                    ),
                    const SizedBox(height: 44),
                    const EditorialHeading('Welcome back', size: 38),
                    const SizedBox(height: 10),
                    const Text(
                      'Sign in to your ANDAZ account.',
                      style: TextStyle(color: AndazColors.muted, fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    const ReferenceLabel('Email address'),
                    TextFormField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        hintText: 'you@example.com',
                        prefixIcon: Icon(Icons.mail_outline_rounded),
                      ),
                      validator: (v) =>
                          RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                              .hasMatch(v?.trim() ?? '')
                          ? null
                          : 'Please enter a valid email',
                    ),
                    const ReferenceLabel('Password'),
                    TextFormField(
                      controller: passwordController,
                      obscureText: _hidePassword,
                      decoration: InputDecoration(
                        hintText: 'Enter your password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: 'Show password',
                          onPressed: () =>
                              setState(() => _hidePassword = !_hidePassword),
                          icon: Icon(
                            _hidePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (v) => v == null || v.isEmpty
                          ? 'Please enter your password'
                          : null,
                      onFieldSubmitted: (_) => login(),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Tooltip(
                              message: 'On Web, keep sign-in after closing the browser. On Android, Firebase keeps sign-in until logout. Passwords are never stored by ANDAZ.',
                              child: Checkbox(
                                value: _remember,
                                onChanged:
                                    _busy ||
                                        !AuthScope.of(context)
                                            .supportsPersistenceChoice
                                    ? null
                                    : (value) =>
                                          setState(() => _remember = value!),
                              ),
                            ),
                            const Text(
                              'Remember me',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => ForgotPasswordScreen(
                                initialEmail: emailController.text.trim(),
                              ),
                            ),
                          ),
                          child: const Text(
                            'Forgot password?',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    ElevatedButton(
                      onPressed: _busy ? null : login,
                      child: Text(_busy ? 'Signing in...' : 'Login'),
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'New to ANDAZ?',
                          style: TextStyle(
                            color: AndazColors.muted,
                            fontSize: 12,
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const SignUpScreen(),
                            ),
                          ),
                          child: const Text('Create an account'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
