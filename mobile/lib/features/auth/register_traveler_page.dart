import '../../l10n/translation_lookup.dart';
import '../../l10n/l10n.dart';
import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'auth_layout.dart';
import '../profile/traveler_contact_fields.dart';
import '../../providers/api_providers.dart';
import '../../providers/profile_providers.dart';
import '../../providers/reservation_providers.dart';
import '../../providers/notification_providers.dart';
import 'google_auth_service.dart';

class RegisterTravelerPage extends ConsumerStatefulWidget {
  const RegisterTravelerPage({super.key, this.google});
  final GoogleSelection? google;

  @override
  ConsumerState<RegisterTravelerPage> createState() =>
      _RegisterTravelerPageState();
}

class _RegisterTravelerPageState extends ConsumerState<RegisterTravelerPage> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _phone = TextEditingController();
  final _confirmation = TextEditingController();
  DateTime? _birthDate;
  String? _wilaya;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _submitting = false;
  bool _showPassword = false;
  bool get _googleMode => widget.google != null;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_googleMode) _prefillGoogle();
  }

  void _prefillGoogle() {
    final email = widget.google?.email;
    if (email != null) _emailController.text = email;
    final name = widget.google?.displayName?.trim().split(RegExp(r'\s+'));
    if (name != null && name.isNotEmpty) {
      if (_firstName.text.isEmpty) _firstName.text = name.first;
      if (name.length > 1 && _lastName.text.isEmpty) {
        _lastName.text = name.skip(1).join(' ');
      }
    }
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _phone.dispose();
    _confirmation.dispose();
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
    try {
      if (_googleMode) {
        await ref
            .read(authRepositoryProvider)
            .googleRegisterTraveler(
              idToken: await ref
                  .read(googleAuthProvider)
                  .idToken(widget.google!),
              firstName: _firstName.text.trim(),
              lastName: _lastName.text.trim(),
              phone: normalizedAlgerianPhone(_phone.text)!,
              dateOfBirth: calendarDate(_birthDate!),
              wilaya: _wilaya!,
            );
      } else {
        await ref
            .read(authRepositoryProvider)
            .registerTraveler(
              email: _emailController.text.trim(),
              password: _passwordController.text,
              firstName: _firstName.text.trim(),
              lastName: _lastName.text.trim(),
              phone: normalizedAlgerianPhone(_phone.text)!,
              dateOfBirth: calendarDate(_birthDate!),
              wilaya: _wilaya!,
            );
      }
      if (!mounted) return;
      ref.invalidate(identityProvider);
      ref.invalidate(travelerProfileProvider);
      ref.invalidate(myReservationsProvider);
      ref.invalidate(notificationsProvider);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Registration could not be completed.');
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
    eyebrow: 'DISCOVER ALGERIA TOGETHER',
    title: 'Join the journey',
    subtitle: 'Create your traveler account to discover trips and keep every request in one place.',
    form: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            LocalizedText(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 16),
          ],
          for (final (label, controller, hint) in [
            ('First name', _firstName, AutofillHints.givenName),
            ('Last name', _lastName, AutofillHints.familyName),
          ]) ...[
            TextFormField(
              controller: controller,
              textCapitalization: TextCapitalization.words,
              autofillHints: [hint],
              decoration: InputDecoration(
                labelText: translateUi(context, label),
                prefixIcon: const Icon(Icons.person_outline),
              ),
              validator: (v) {
                if (!hasNameLetter(v ?? '')) {
                  return label == 'First name'
                      ? context.l10n.enterFirstName
                      : context.l10n.enterLastName;
                }
                if ((_firstName.text.trim().runes.length +
                        _lastName.text.trim().runes.length +
                        1) >
                    160) {
                  return translateUi(
                    context,
                    'Use at most 160 characters for your full name',
                  );
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: _emailController,
            readOnly: _googleMode,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: translateUi(context, 'Email address'),
              prefixIcon: Icon(Icons.mail_outline),
            ),
            validator: (value) =>
                value == null ||
                    value.trim().length > 254 ||
                    !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch(value.trim())
                ? translateUi(context, 'Enter a valid email address')
                : null,
          ),
          const SizedBox(height: 16),
          TravelerContactFields(
            phone: _phone,
            birthDate: _birthDate,
            wilaya: _wilaya,
            onDate: (date) => setState(() => _birthDate = date),
            onWilaya: (code) => setState(() => _wilaya = code),
          ),
          const SizedBox(height: 16),
          if (!_googleMode) ...[
            TextFormField(
              controller: _passwordController,
              obscureText: !_showPassword,
              autofillHints: const [AutofillHints.newPassword],
              decoration: InputDecoration(
                labelText: translateUi(context, 'Create password'),
                helperText: translateUi(context, 'At least 6 characters'),
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: translateUi(
                    context,
                    _showPassword ? 'Hide password' : 'Show password',
                  ),
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                  icon: Icon(
                    _showPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.runes.length < 6) {
                  return translateUi(context, 'Use at least 6 characters');
                }
                if (value.runes.length > 128) {
                  return translateUi(context, 'Use at most 128 characters');
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirmation,
              obscureText: !_showPassword,
              autofillHints: const [AutofillHints.newPassword],
              decoration: InputDecoration(
                labelText: translateUi(context, 'Confirm password'),
                prefixIcon: Icon(Icons.lock_outline),
              ),
              validator: (v) =>
                  v != _passwordController.text || (v ?? '').isEmpty
                  ? translateUi(context, 'Passwords must match')
                  : null,
            ),
          ],
          const SizedBox(height: 24),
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
                : const LocalizedText('Create traveler account'),
          ),
        ],
      ),
    ),
    footer: Column(
      children: [
        TextButton(
          onPressed: () => context.go('/auth-method?mode=signin'),
          child: const LocalizedText('Already have an account? Sign in'),
        ),
        TextButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go('/register', extra: widget.google),
          child: const LocalizedText('Choose a different account type'),
        ),
      ],
    ),
  );
}
