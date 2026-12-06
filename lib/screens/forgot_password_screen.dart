import '../services/auth_service.dart';

import 'package:flutter/material.dart';

import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});
  final String initialEmail;
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _sent = false;
  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  bool _busy = false;
  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final auth = AuthScope.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await auth.resetPassword(_email.text.trim());
      if (mounted) setState(() => _sent = true);
    } on AuthFailure catch (e) {
      if (mounted) previewMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 34, 24, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AndazColors.gold.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.lock_reset_rounded,
                      size: 32,
                      color: AndazColors.bronze,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const EditorialHeading('Forgot password?', size: 38),
                const SizedBox(height: 12),
                const Text(
                  'Enter the email associated with your account.\nRequest password reset instructions below.',
                  style: TextStyle(
                    color: AndazColors.muted,
                    height: 1.8,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 22),
                const ReferenceLabel('Email address'),
                Form(
                  key: _form,
                  child: TextFormField(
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
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(_busy ? 'Sending...' : 'Send reset link'),
                ),
                const SizedBox(height: 28),
                if (_sent)
                  ReferencePanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.mark_email_read_outlined,
                          color: AndazColors.bronze,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Check your inbox',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'If an account exists for this email, you will receive password reset instructions. Please also check your spam folder.',
                          style: const TextStyle(
                            color: AndazColors.muted,
                            height: 1.7,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 28),
                TextButton(
                  onPressed: () => Navigator.maybePop(context),
                  child: const Text('Back to login'),
                ),
                if (_sent)
                  TextButton(
                    onPressed: () => setState(() => _sent = false),
                    child: const Text('Use another email'),
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
