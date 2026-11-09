import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_spacing.dart';
import '../domain/auth_session.dart';
import '../../shared/data/fake_repositories.dart';
import '../../shared/domain/repositories.dart';
import 'auth_providers.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FakeAuthRepository(),
);

class AuthPage extends StatelessWidget {
  const AuthPage({super.key, required this.mode});

  final AuthPageMode mode;

  @override
  Widget build(BuildContext context) => switch (mode) {
    AuthPageMode.welcome => const WelcomePage(),
    AuthPageMode.roleSelection => const RoleSelectionPage(),
    AuthPageMode.login => const LoginPage(),
    AuthPageMode.register => const TravelerSignupPage(),
    AuthPageMode.recovery => const PasswordRecoveryPage(),
  };
}

enum AuthPageMode { welcome, roleSelection, login, register, recovery }

class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SafraSpacing.screenHorizontal),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 28),
            const _SafraBrand(),
            const SizedBox(height: 40),
            Text(title, style: Theme.of(context).textTheme.headlineLarge),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(subtitle!, style: Theme.of(context).textTheme.bodyMedium),
            ],
            const SizedBox(height: 24),
            child,
          ],
        ),
      ),
    ),
  );
}

class _SafraBrand extends StatelessWidget {
  const _SafraBrand();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        'Safra',
        style: Theme.of(context).textTheme.headlineLarge
            ?.copyWith(color: SafraColors.primary),
      ),
      const SizedBox(width: 6),
      const Icon(Icons.wb_sunny_outlined, color: SafraColors.goldenYellow),
    ],
  );
}

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) => _AuthScaffold(
    title: 'Discover Algeria with Safra',
    subtitle: 'Find trusted local trips and make reservations with confidence.',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => context.go(SafraRoutes.roleSelection),
          child: const Text('Start exploring'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => context.go(SafraRoutes.login),
          child: const Text('I already have an account'),
        ),
      ],
    ),
  );
}

class RoleSelectionPage extends StatelessWidget {
  const RoleSelectionPage({super.key});

  @override
  Widget build(BuildContext context) => _AuthScaffold(
    title: 'Choose your account',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RoleButton(
          title: 'Traveler',
          subtitle: 'Discover trips and request reservations',
          onPressed: () => context.go(SafraRoutes.login),
        ),
        const SizedBox(height: 12),
        _RoleButton(
          title: 'Agency',
          subtitle: 'Agency registration is handled separately',
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Agency registration is coming soon.'),
            ),
          ),
        ),
      ],
    ),
  );
}

class _RoleButton extends StatelessWidget {
  const _RoleButton({
    required this.title,
    required this.subtitle,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.all(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(subtitle),
      ],
    ),
  );
}

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(authRepositoryProvider)
          .signIn(
            identifier: _identifierController.text.trim(),
            password: _passwordController.text,
          );
      if (!mounted) return;
      if (result.accountType == AccountType.traveler) {
        ref.read(authSessionProvider.notifier).signInAsTraveler();
        context.go(SafraRoutes.explore);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Unable to sign in. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => _AuthScaffold(
    title: 'Welcome back',
    subtitle: 'Sign in to continue your journey.',
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _identifierController,
            decoration: const InputDecoration(labelText: 'Email or phone'),
            keyboardType: TextInputType.emailAddress,
            validator: _requiredValidator,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: 'Password',
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) => value == null || value.length < 8
                ? 'Password must be at least 8 characters'
                : null,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.go(SafraRoutes.passwordRecovery),
              child: const Text('Forgot password?'),
            ),
          ),
          if (_error != null) _ErrorText(_error!),
          FilledButton(
            onPressed: _loading ? null : _submit,
            child: _loading
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Sign in'),
          ),
          TextButton(
            onPressed: () => context.go(SafraRoutes.travelerRegistration),
            child: const Text('Create a traveler account'),
          ),
        ],
      ),
    ),
  );
}

class TravelerSignupPage extends ConsumerStatefulWidget {
  const TravelerSignupPage({super.key});

  @override
  ConsumerState<TravelerSignupPage> createState() => _TravelerSignupPageState();
}

class _TravelerSignupPageState extends ConsumerState<TravelerSignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _consent = false;
  bool _loading = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || !_consent) {
      if (!_consent) {
        setState(() => _error = 'Please accept the Safra terms to continue.');
      }
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(authRepositoryProvider)
          .registerTraveler(
            fullName: _nameController.text.trim(),
            identifier: _identifierController.text.trim(),
            password: _passwordController.text,
          );
      if (!mounted) return;
      if (result.accountType == AccountType.traveler) {
        ref.read(authSessionProvider.notifier).signInAsTraveler();
        context.go(SafraRoutes.explore);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Unable to create your account. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => _AuthScaffold(
    title: 'Create your traveler account',
    subtitle: 'Plan your next Algerian adventure.',
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Full name'),
            textCapitalization: TextCapitalization.words,
            validator: _requiredValidator,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _identifierController,
            decoration: const InputDecoration(labelText: 'Email or phone'),
            keyboardType: TextInputType.emailAddress,
            validator: _requiredValidator,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: 'Password',
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) => value == null || value.length < 8
                ? 'Password must be at least 8 characters'
                : null,
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _consent,
            onChanged: (value) => setState(() => _consent = value ?? false),
            title: const Text('I accept the Safra terms and traveler charter.'),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          if (_error != null) _ErrorText(_error!),
          FilledButton(
            onPressed: _loading ? null : _submit,
            child: _loading
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Create account'),
          ),
        ],
      ),
    ),
  );
}

class PasswordRecoveryPage extends ConsumerStatefulWidget {
  const PasswordRecoveryPage({super.key});

  @override
  ConsumerState<PasswordRecoveryPage> createState() =>
      _PasswordRecoveryPageState();
}

class _PasswordRecoveryPageState extends ConsumerState<PasswordRecoveryPage> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  bool _loading = false;
  bool _success = false;

  @override
  void dispose() {
    _identifierController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    await ref
        .read(authRepositoryProvider)
        .requestPasswordReset(_identifierController.text.trim());
    if (mounted) {
      setState(() {
        _loading = false;
        _success = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) => _AuthScaffold(
    title: 'Recover your password',
    subtitle: 'Enter your email or phone. We will continue through the configured recovery channel.',
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _identifierController,
            decoration: const InputDecoration(labelText: 'Email or phone'),
            validator: _requiredValidator,
          ),
          const SizedBox(height: 16),
          if (_success)
            const _SuccessText(
              'If an account exists, recovery instructions will be sent through the approved channel.',
            )
          else
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Request recovery'),
            ),
          TextButton(
            onPressed: () => context.go(SafraRoutes.login),
            child: const Text('Back to sign in'),
          ),
        ],
      ),
    ),
  );
}

String? _requiredValidator(String? value) =>
    value == null || value.trim().isEmpty ? 'This field is required' : null;

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}

class _SuccessText extends StatelessWidget {
  const _SuccessText(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: SafraColors.sage,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(message),
  );
}
