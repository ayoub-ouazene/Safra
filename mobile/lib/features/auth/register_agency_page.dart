import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../../providers/api_providers.dart';
import '../../providers/notification_providers.dart';
import '../profile/traveler_contact_fields.dart';
import 'auth_layout.dart';
import 'google_auth_service.dart';

class RegisterAgencyPage extends ConsumerStatefulWidget {
  const RegisterAgencyPage({super.key, this.google});
  final GoogleSelection? google;

  @override
  ConsumerState<RegisterAgencyPage> createState() => _RegisterAgencyPageState();
}

class _RegisterAgencyPageState extends ConsumerState<RegisterAgencyPage> {
  final _formKey = GlobalKey<FormState>();
  final _errorKey = GlobalKey();
  final _agencyName = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();
  final _description = TextEditingController();
  final _website = TextEditingController();
  String? _wilaya;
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
    if (email != null) _email.text = email;
  }

  @override
  void dispose() {
    _agencyName.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    for (final controller in [
      _confirmation,
      _city,
      _address,
      _description,
      _website,
    ]) {
      controller.dispose();
    }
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
            .googleRegisterAgency(
              idToken: await ref
                  .read(googleAuthProvider)
                  .idToken(widget.google!),
              agencyName: _agencyName.text.trim(),
              contactPhoneE164: normalizedAlgerianPhone(_phone.text)!,
              wilayaCode: _wilaya,
              city: _city.text.trim(),
              address: _address.text.trim(),
              description: _description.text.trim(),
              website: _website.text.trim(),
            );
      } else {
        await ref
            .read(authRepositoryProvider)
            .registerAgency(
              email: _email.text.trim(),
              password: _password.text,
              agencyName: _agencyName.text.trim(),
              contactPhoneE164: normalizedAlgerianPhone(_phone.text)!,
              wilayaCode: _wilaya,
              city: _city.text.trim(),
              address: _address.text.trim(),
              description: _description.text.trim(),
              website: _website.text.trim(),
            );
      }
      if (!mounted) return;
      ref.invalidate(notificationsProvider);
    } on ApiException catch (error) {
      final details = error.details;
      final fields = details is List
          ? details
                .whereType<Map>()
                .map((item) {
                  final loc = item['location'];
                  final name = loc is List && loc.isNotEmpty
                      ? loc.last.toString().replaceAll('_', ' ')
                      : 'Field';
                  return '$name: ${item['message']}';
                })
                .join('\n')
          : '';
      if (mounted) {
        setState(() => _error = fields.isEmpty ? error.message : fields);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Registration could not be completed.');
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
        if (_error != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final target = _errorKey.currentContext;
            if (target != null) Scrollable.ensureVisible(target);
          });
        }
      }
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
            _ErrorText(key: _errorKey, message: _error!),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: _agencyName,
            maxLength: 180,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: translateUi(context, 'Agency name'),
              prefixIcon: const Icon(Icons.business_outlined),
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
              helperText: translateUi(context, '0555 12 34 56'),
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
            validator: (value) =>
                value == null || normalizedAlgerianPhone(value) == null
                ? translateUi(context, 'Enter a valid Algerian phone number')
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _email,
            readOnly: _googleMode,
            maxLength: 254,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: translateUi(context, 'Email address'),
              prefixIcon: const Icon(Icons.mail_outline),
            ),
            validator: (value) =>
                value == null ||
                    !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch(value.trim())
                ? translateUi(context, 'Enter a valid email address')
                : null,
          ),
          const SizedBox(height: 16),
          if (!_googleMode) ...[
            TextFormField(
              controller: _password,
              obscureText: !_showPassword,
              textInputAction: TextInputAction.next,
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
              validator: (value) =>
                  value == null || (value.length < 6 || value.length > 128)
                  ? translateUi(context, 'Use 6 to 128 characters')
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirmation,
              obscureText: !_showPassword,
              decoration: InputDecoration(
                labelText: translateUi(context, 'Confirm password'),
              ),
              validator: (value) => value != _password.text
                  ? translateUi(context, 'Passwords must match')
                  : null,
            ),
          ],
          const SizedBox(height: 24),
          LocalizedText(
            'Agency profile (optional)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _wilaya,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: translateUi(context, 'Wilaya'),
            ),
            items: [
              for (final w
                  in ref.watch(residenceWilayasProvider).valueOrNull ??
                      const [])
                DropdownMenuItem<String>(value: w.code, child: Text(w.label)),
            ],
            onChanged: (v) => setState(() => _wilaya = v),
          ),
          for (final (controller, label) in [
            (_city, 'City'),
            (_address, 'Address'),
            (_description, 'Agency description'),
            (_website, 'Website'),
          ]) ...[
            const SizedBox(height: 16),
            TextFormField(
              controller: controller,
              decoration: InputDecoration(
                labelText: translateUi(context, label),
              ),
              maxLength: controller == _city ? 120 : null,
              maxLines: controller == _description ? 3 : 1,
              keyboardType: controller == _website
                  ? TextInputType.url
                  : TextInputType.text,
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
                : const LocalizedText('Create agency account'),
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
      ],
    ),
  );
}

class _ErrorText extends StatelessWidget {
  const _ErrorText({required this.message, super.key});
  final String message;

  @override
  Widget build(BuildContext context) => LocalizedText(
    message,
    style: TextStyle(color: Theme.of(context).colorScheme.error),
  );
}
