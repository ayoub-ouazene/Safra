import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
import '../../data/repositories/auth_repository.dart';
import '../../l10n/l10n.dart';
import '../../l10n/localized_text.dart';
import '../../providers/api_providers.dart';
import '../../providers/notification_providers.dart';
import '../../providers/profile_providers.dart';
import '../../providers/reservation_providers.dart';
import 'auth_layout.dart';
import 'google_auth_button.dart';
import 'google_auth_service.dart';

class AuthMethodPage extends ConsumerStatefulWidget {
  const AuthMethodPage({
    super.key,
    required this.isRegistration,
    this.registrationRole,
    this.returnPath,
  });

  final bool isRegistration;
  final String? registrationRole;
  final String? returnPath;

  @override
  ConsumerState<AuthMethodPage> createState() => _AuthMethodPageState();
}

class _AuthMethodPageState extends ConsumerState<AuthMethodPage> {
  bool _submitting = false;
  String? _error;
  AuthAttempt? _attempt;
  GoogleAuthFlow? _flow;

  @override
  void dispose() {
    _attempt?.cancel();
    _flow?.close();
    super.dispose();
  }

  String _next(String path, {String? mode}) => Uri(
    path: path,
    queryParameters: {'mode': ?mode, 'from': ?widget.returnPath},
  ).toString();

  String get _registrationFormPath => switch (widget.registrationRole) {
    'traveler' => '/register/traveler',
    'agency' => '/register/agency',
    _ => '/register',
  };

  Future<void> _continueWithGoogle() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final route = ModalRoute.of(context);
    final google = ref.read(googleAuthProvider);
    final auth = ref.read(authRepositoryProvider);
    final flow = _flow = google.begin();
    final attempt = _attempt = auth.beginAttempt(
      isCurrent: () => mounted && route?.isCurrent == true && flow.isCurrent,
      onCommitted: flow.keepSession,
    );
    GoogleSelection? selected;
    try {
      selected = await flow.chooseAccount();
      if (!attempt.isCurrent || selected == null) return;
      final token = await google.idToken(selected);
      if (await auth.googleLogin(token, attempt) == null || !mounted) return;
      ref.invalidate(identityProvider);
      ref.invalidate(travelerProfileProvider);
      ref.invalidate(myReservationsProvider);
      ref.invalidate(notificationsProvider);
    } on ApiException catch (error) {
      if (!mounted || !attempt.isCurrent) return;
      if (error.code == 'GOOGLE_REGISTRATION_REQUIRED') {
        await context.push(
          _next(widget.isRegistration ? _registrationFormPath : '/register'),
          extra: selected,
        );
      } else if (error.code == 'GOOGLE_LINK_REQUIRED') {
        await context.push(_next('/login'), extra: selected);
      } else {
        setState(
          () => _error = error.code == 'GOOGLE_MAILBOX_VERIFICATION_REQUIRED'
              ? context.l10n.googleMailboxVerificationRequired
              : error.message,
        );
      }
    } catch (_) {
      if (attempt.isCurrent) {
        setState(() => _error = 'Google sign-in could not be completed.');
      }
    } finally {
      attempt.cancel();
      flow.close();
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
    eyebrow: 'DISCOVER ALGERIA TOGETHER',
    title: widget.isRegistration ? 'Create your Safra account' : 'Welcome back',
    subtitle: 'Choose how you want to continue.',
    form: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SafraColors.errorSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: LocalizedText(
              _error!,
              style: SafraTypography.secondary.copyWith(
                color: SafraColors.error,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (GoogleAuthService.isSupported) ...[
          GoogleAuthButton(
            onPressed: _submitting ? null : _continueWithGoogle,
            loading: _submitting,
          ),
          const SizedBox(height: 16),
        ],
        FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: _submitting
              ? null
              : () => context.push(
                  _next(
                    widget.isRegistration ? _registrationFormPath : '/login',
                  ),
                ),
          icon: const Icon(Icons.mail_outline),
          label: LocalizedText(
            widget.isRegistration
                ? 'Create an account with email'
                : 'Sign in with email',
            textAlign: TextAlign.center,
          ),
        ),
      ],
    ),
    footer: TextButton(
      onPressed: _submitting
          ? null
          : () => widget.isRegistration
                ? context.pushReplacement(_next('/auth-method', mode: 'signin'))
                : context.pushReplacement(_next('/register')),
      child: LocalizedText(
        widget.isRegistration
            ? 'Already have an account? Sign in'
            : 'New to Safra? Create an account',
        textAlign: TextAlign.center,
      ),
    ),
  );
}
