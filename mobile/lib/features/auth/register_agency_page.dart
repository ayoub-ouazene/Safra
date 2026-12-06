import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../../providers/api_providers.dart';
import '../../providers/notification_providers.dart';
import 'auth_layout.dart';

class RegisterAgencyPage extends ConsumerStatefulWidget {
  const RegisterAgencyPage({super.key});

  @override
  ConsumerState<RegisterAgencyPage> createState() => _RegisterAgencyPageState();
}

class _RegisterAgencyPageState extends ConsumerState<RegisterAgencyPage> {
  final _formKey = GlobalKey<FormState>();
  final _agencyName = TextEditingController();
  final _phone = TextEditingController(text: '+213');
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  bool _showPassword = false;
  String? _error;

  @override
  void dispose() {
    _agencyName.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .registerAgency(
            email: _email.text.trim(),
            password: _password.text,
            agencyName: _agencyName.text.trim(),
            contactPhoneE164: _phone.text.trim(),
          );
      if (!mounted) return;
      ref.invalidate(notificationsProvider);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Registration could not be completed.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
    eyebrow: 'BUILD YOUR NEXT EXPEDITION',
    title: 'Create an agency account',
    subtitle:
        'Publish expeditions and manage every traveler request in one place.',
    form: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            _ErrorText(message: _error!),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: _agencyName,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: translateUi(context, 'Agency name'),
              prefixIcon: Icon(Icons.business_outlined),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? translateUi(context, 'Enter your agency name')
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: translateUi(context, 'Contact phone'),
              helperText: translateUi(
                context,
                'Use international format, for example +213555123456',
              ),
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            validator: (value) =>
                value == null ||
                    !RegExp(r'^\+[1-9][0-9]{7,14}$').hasMatch(value.trim())
                ? translateUi(
                    context,
                    'Enter a valid international phone number',
                  )
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: translateUi(context, 'Email address'),
              prefixIcon: Icon(Icons.mail_outline),
            ),
            validator: (value) =>
                value == null ||
                    !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch(value.trim())
                ? translateUi(context, 'Enter a valid email address')
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _password,
            obscureText: !_showPassword,
            onFieldSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: translateUi(context, 'Create password'),
              helperText: translateUi(context, 'At least 12 characters'),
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
            validator: (value) => value == null || value.length < 12
                ? translateUi(context, 'Use at least 12 characters')
                : null,
          ),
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
                : const LocalizedText('Create agency account'),
          ),
        ],
      ),
    ),
    footer: TextButton(
      onPressed: () => context.go('/login'),
      child: const LocalizedText('Already have an account? Sign in'),
    ),
  );
}

class _ErrorText extends StatelessWidget {
  const _ErrorText({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => LocalizedText(
    message,
    style: TextStyle(color: Theme.of(context).colorScheme.error),
  );
}
