import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';
import '../../l10n/l10n.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/theme/safra_colors.dart';
import '../../data/repositories/auth_repository.dart';
import 'auth_layout.dart';
import '../../providers/api_providers.dart';
import '../../providers/profile_providers.dart';
import '../../providers/reservation_providers.dart';
import '../../providers/notification_providers.dart';
import 'google_auth_service.dart';
import 'password_recovery_navigation.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({
    super.key,
    this.google,
    this.registrationComplete = false,
    this.passwordResetComplete = false,
  });

  final GoogleSelection? google;
  final bool registrationComplete;
  final bool passwordResetComplete;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _submitting = false;
  bool _showPassword = false;
  bool get _linkGoogleAfterPassword => widget.google != null;
  String? _error;
  AuthAttempt? _attempt;

  @override
  void initState() {
    super.initState();
    if (_linkGoogleAfterPassword) {
      _emailController.text = widget.google!.email;
    }
  }

  @override
  void dispose() {
    _attempt?.cancel();
    widget.google?.flow?.close();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final route = ModalRoute.of(context);
    final auth = ref.read(authRepositoryProvider);
    final google = ref.read(googleAuthProvider);
    final selection = widget.google;
    final flow = selection?.flow;
    final attempt = _attempt = auth.beginAttempt(
      isCurrent: () =>
          mounted && route?.isCurrent == true && (flow?.isCurrent ?? true),
      onCommitted: flow?.keepSession,
    );
    try {
      final token = selection == null ? null : await google.idToken(selection);
      if (!attempt.isCurrent) return;
      final result = await auth.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        googleIdToken: token,
        attempt: attempt,
      );
      if (!mounted || result == null) return;
      ref.invalidate(identityProvider);
      ref.invalidate(travelerProfileProvider);
      ref.invalidate(myReservationsProvider);
      ref.invalidate(notificationsProvider);
    } on ApiException catch (error) {
      if (!attempt.isCurrent) return;
      setState(
        () => _error = error.code == 'GOOGLE_MAILBOX_VERIFICATION_REQUIRED'
            ? context.l10n.googleMailboxVerificationRequired
            : error.message,
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = _linkGoogleAfterPassword
              ? 'Choose your Google account again.'
              : 'Unable to sign in. Please try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
    eyebrow: 'YOUR SAFRA JOURNEY STARTS HERE',
    title: 'Welcome back',
    subtitle: _linkGoogleAfterPassword
        ? 'Sign in with your Safra password to link Google.'
        : 'Sign in to discover expeditions or manage the ones you publish.',
    form: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.registrationComplete) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                context.l10n.registrationCompleted,
                style: SafraTypography.body,
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (widget.passwordResetComplete) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                context.l10n.recoveryPasswordChanged,
                style: SafraTypography.body,
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (_error != null) ...[
            _ErrorBanner(message: _error!),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: _emailController,
            readOnly: _linkGoogleAfterPassword,
            textDirection: TextDirection.ltr,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: translateUi(context, 'Email address'),
              prefixIcon: Icon(Icons.mail_outline),
              hintText: translateUi(context, 'you@example.com'),
            ),
            validator: (value) =>
                value == null ||
                    !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch(value.trim())
                ? translateUi(context, 'Enter a valid email address')
                : null,
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _passwordController,
            obscureText: !_showPassword,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: translateUi(context, 'Password'),
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: translateUi(
                  context,
                  _showPassword ? 'Hide password' : 'Show password',
                ),
                onPressed: () => setState(() => _showPassword = !_showPassword),
                icon: Icon(
                  _showPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              ),
            ),
            validator: (value) => value == null || value.isEmpty
                ? translateUi(context, 'Enter your password')
                : null,
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: _submitting
                  ? null
                  : () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      context.push<void>(
                        forgotPasswordPath,
                        extra: PasswordRecoveryPrefill(
                          _emailController.text.trim(),
                        ),
                      );
                    },
              child: Text(context.l10n.recoveryForgotAction),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const LocalizedText('Sign in'),
          ),
        ],
      ),
    ),
    footer: Column(
      children: [
        TextButton(
          onPressed: () => context.go('/auth-method?mode=register'),
          child: const LocalizedText('New to Safra? Create an account'),
        ),
        TextButton(
          onPressed: () => context.go('/'),
          child: const LocalizedText('Back to welcome'),
        ),
      ],
    ),
  );
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: SafraColors.errorSurface,
      borderRadius: BorderRadius.circular(10),
    ),
    child: LocalizedText(
      message,
      style: SafraTypography.secondary.copyWith(color: SafraColors.error),
    ),
  );
}
