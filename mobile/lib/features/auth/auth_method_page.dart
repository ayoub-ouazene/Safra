import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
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
    this.returnPath,
  });

  final bool isRegistration;
  final String? returnPath;

  @override
  ConsumerState<AuthMethodPage> createState() => _AuthMethodPageState();
}

class _AuthMethodPageState extends ConsumerState<AuthMethodPage> {
  bool _submitting = false;
  String? _error;

  String _next(String path, {String? mode}) => Uri(
    path: path,
    queryParameters: {'mode': ?mode, 'from': ?widget.returnPath},
  ).toString();

  Future<void> _continueWithGoogle() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    GoogleSelection? selected;
    try {
      final google = ref.read(googleAuthProvider);
      selected = await google.chooseAccount();
      if (!mounted || selected == null) return;
      final token = await google.idToken(selected);
      if (!mounted) return;
      await ref.read(authRepositoryProvider).googleLogin(token);
      if (!mounted) return;
      ref.invalidate(identityProvider);
      ref.invalidate(travelerProfileProvider);
      ref.invalidate(myReservationsProvider);
      ref.invalidate(notificationsProvider);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.code == 'GOOGLE_REGISTRATION_REQUIRED') {
        context.push(_next('/register'), extra: selected);
      } else if (error.code == 'GOOGLE_LINK_REQUIRED') {
        context.push(_next('/login'), extra: selected);
      } else {
        setState(() => _error = error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Google sign-in could not be completed.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
    eyebrow: 'YOUR SAFRA JOURNEY STARTS HERE',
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
        ElevatedButton.icon(
          onPressed: _submitting
              ? null
              : () => context.push(
                  _next(widget.isRegistration ? '/register' : '/login'),
                ),
          icon: const Icon(Icons.mail_outline),
          label: const LocalizedText('Continue with email'),
        ),
      ],
    ),
    footer: Column(
      children: [
        TextButton(
          onPressed: _submitting
              ? null
              : () => context.pushReplacement(
                  _next(
                    '/auth-method',
                    mode: widget.isRegistration ? 'signin' : 'register',
                  ),
                ),
          child: LocalizedText(
            widget.isRegistration
                ? 'Already have an account? Sign in'
                : 'New to Safra? Create an account',
          ),
        ),
        TextButton(
          onPressed: _submitting ? null : () => context.go('/'),
          child: const LocalizedText('Back to welcome'),
        ),
      ],
    ),
  );
}
