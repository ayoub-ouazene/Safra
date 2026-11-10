import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/safra_spacing.dart';
import 'auth_providers.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext c) => _Page(
    title: 'Travel Algeria, your way',
    subtitle: 'Discover memorable trips with trusted local agencies.',
    child: Column(
      children: [
        FilledButton(
          onPressed: () => c.go('/auth/role'),
          child: const Text('Get started'),
        ),
        TextButton(
          onPressed: () => c.go('/auth/login'),
          child: const Text('I already have an account'),
        ),
      ],
    ),
  );
}

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});
  @override
  Widget build(BuildContext c) => _Page(
    title: 'Choose your account',
    subtitle: 'Start exploring as a traveler or register your agency.',
    child: Column(
      children: [
        FilledButton(
          onPressed: () => c.go('/auth/login'),
          child: const Text('Traveler'),
        ),
        OutlinedButton(
          onPressed: () => c.go('/auth/login'),
          child: const Text('Agency owner'),
        ),
      ],
    ),
  );
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginState();
}

class _LoginState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final id = TextEditingController(), pw = TextEditingController();
  bool busy = false, obscurePassword = true;
  String? error;
  @override
  void dispose() {
    id.dispose();
    pw.dispose();
    super.dispose();
  }

  Future<void> go() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref
          .read(authSessionProvider.notifier)
          .signIn(identifier: id.text.trim(), password: pw.text);
      if (mounted) context.go('/explore');
    } catch (_) {
      if (mounted)
        setState(() => error = 'Unable to sign in. Check your details.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) => _Page(
    title: 'Welcome back',
    subtitle: 'Sign in to continue your journey.',
    child: Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: id,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email or phone'),
            validator: _identifierValidator,
          ),
          const SizedBox(height: SafraSpacing.sm),
          TextFormField(
            controller: pw,
            obscureText: obscurePassword,
            decoration: InputDecoration(
              labelText: 'Password',
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => obscurePassword = !obscurePassword),
                icon: Icon(
                  obscurePassword ? Icons.visibility : Icons.visibility_off,
                ),
              ),
            ),
            validator: _passwordValidator,
          ),
          if (error != null) _ErrorText(error!),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => c.go('/auth/forgot-password'),
              child: const Text('Forgot password?'),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: busy ? null : go,
              child: busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Sign in'),
            ),
          ),
          TextButton(
            onPressed: () => c.go('/auth/register/traveler'),
            child: const Text('Create a traveler account'),
          ),
        ],
      ),
    ),
  );
}

String? _identifierValidator(String? value) {
  final input = value?.trim() ?? '';
  if (input.isEmpty) return 'Email or phone is required';
  if (input.contains('@') &&
      !RegExp(r'^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$').hasMatch(input)) {
    return 'Enter a valid email';
  }
  return null;
}

String? _passwordValidator(String? value) {
  if ((value ?? '').length < 8) return 'Use at least 8 characters';
  return null;
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}

class TravelerRegistrationScreen extends ConsumerStatefulWidget {
  const TravelerRegistrationScreen({super.key});
  @override
  ConsumerState<TravelerRegistrationScreen> createState() => _RegState();
}

class _RegState extends ConsumerState<TravelerRegistrationScreen> {
  final name = TextEditingController(),
      id = TextEditingController(),
      pw = TextEditingController();
  bool consent = false, busy = false;
  @override
  void dispose() {
    name.dispose();
    id.dispose();
    pw.dispose();
    super.dispose();
  }

  Future<void> go() async {
    if (!consent) return;
    setState(() => busy = true);
    await ref
        .read(authSessionProvider.notifier)
        .registerTraveler(
          fullName: name.text,
          identifier: id.text,
          password: pw.text,
        );
    if (mounted) context.go('/explore');
  }

  @override
  Widget build(BuildContext c) => _Page(
    title: 'Create your account',
    subtitle: 'Join Safra and start discovering Algeria.',
    child: Column(
      children: [
        TextField(
          controller: name,
          decoration: const InputDecoration(labelText: 'Full name'),
        ),
        const SizedBox(height: SafraSpacing.sm),
        TextField(
          controller: id,
          decoration: const InputDecoration(labelText: 'Email or phone'),
        ),
        const SizedBox(height: SafraSpacing.sm),
        TextField(
          controller: pw,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Password'),
        ),
        CheckboxListTile(
          value: consent,
          onChanged: (v) => setState(() => consent = v ?? false),
          title: const Text('I agree to the terms and privacy policy'),
          contentPadding: EdgeInsets.zero,
        ),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: busy || !consent ? null : go,
            child: Text(busy ? 'Creating…' : 'Create account'),
          ),
        ),
      ],
    ),
  );
}

class PasswordRecoveryScreen extends ConsumerStatefulWidget {
  const PasswordRecoveryScreen({super.key});
  @override
  ConsumerState<PasswordRecoveryScreen> createState() => _RecoveryState();
}

class _RecoveryState extends ConsumerState<PasswordRecoveryScreen> {
  final id = TextEditingController();
  bool sent = false;
  @override
  void dispose() {
    id.dispose();
    super.dispose();
  }

  Future<void> go() async {
    await ref.read(authRepositoryProvider).requestPasswordReset(id.text);
    if (mounted) setState(() => sent = true);
  }

  @override
  Widget build(BuildContext c) => _Page(
    title: 'Reset your password',
    subtitle: sent
        ? 'If an account matches, recovery instructions are on the way.'
        : 'Enter your email or phone and we’ll help you get back in.',
    child: Column(
      children: [
        TextField(
          controller: id,
          decoration: const InputDecoration(labelText: 'Email or phone'),
        ),
        const SizedBox(height: SafraSpacing.md),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: sent ? null : go,
            child: const Text('Send recovery instructions'),
          ),
        ),
      ],
    ),
  );
}

class _Page extends StatelessWidget {
  const _Page({
    required this.title,
    required this.subtitle,
    required this.child,
  });
  final String title, subtitle;
  final Widget child;
  @override
  Widget build(BuildContext c) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SAFRA',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
                  ),
                  const SizedBox(height: 48),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(subtitle),
                  const SizedBox(height: 32),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
