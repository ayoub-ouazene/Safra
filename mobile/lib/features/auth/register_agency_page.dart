import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../agency/agency_catalog_cubit.dart';
import '../profile/traveler_contact_fields.dart';
import 'auth_layout.dart';
import 'auth_cubit.dart';

class RegisterAgencyPage extends StatefulWidget {
  const RegisterAgencyPage({super.key});

  @override
  State<RegisterAgencyPage> createState() => _RegisterAgencyPageState();
}

class _RegisterAgencyPageState extends State<RegisterAgencyPage> {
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
  bool _showPassword = false;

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
    if (context.read<AuthCubit>().state.isSubmitting ||
        !_formKey.currentState!.validate()) {
      return;
    }
    await context.read<AuthCubit>().registerAgency(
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

  @override
  Widget build(BuildContext context) => BlocConsumer<AuthCubit, AuthState>(
    listener: (context, state) {
      if (state.status == AuthStatus.failed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target = _errorKey.currentContext;
          if (target != null) Scrollable.ensureVisible(target);
        });
      }
    },
    builder: (context, authState) => AuthLayout(
      eyebrow: 'BUILD YOUR NEXT EXPEDITION',
      title: 'Create an agency account',
      subtitle:
          'Publish expeditions and manage every traveler request in one place.',
      form: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (authState.errorMessage != null) ...[
              _ErrorText(key: _errorKey, message: authState.errorMessage!),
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
            const SizedBox(height: 24),
            LocalizedText(
              'Agency profile (optional)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            BlocBuilder<AgencyCatalogCubit, AgencyCatalogState>(
              builder: (context, catalog) => DropdownButtonFormField<String>(
                initialValue: catalog.status == AgencyCatalogStatus.loaded
                    ? _wilaya
                    : null,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: translateUi(context, 'Wilaya'),
                ),
                items: [
                  for (final w in catalog.wilayas)
                    DropdownMenuItem<String>(
                      value: w.code,
                      child: Text(w.label),
                    ),
                ],
                onChanged: catalog.status == AgencyCatalogStatus.loaded
                    ? (v) => setState(() => _wilaya = v)
                    : null,
              ),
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
              onPressed: authState.isSubmitting ? null : _submit,
              child: authState.isSubmitting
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
