import '../../l10n/translation_lookup.dart';
import '../../l10n/l10n.dart';
import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/repositories/auth_repository.dart';
import '../../providers/notification_providers.dart';
import '../../providers/profile_providers.dart';
import '../../providers/reservation_providers.dart';
import 'auth_layout.dart';
import 'pending_registration_controller.dart';
import 'registration_copy.dart';
import 'registration_validation.dart';
import '../../data/models/email_registration_models.dart';
import '../profile/traveler_contact_fields.dart';
import '../../providers/api_providers.dart';
import 'google_auth_service.dart';
import '../../core/network/api_client.dart';
import 'id_scan_page.dart';
import 'id_scan_result.dart';
import 'registration_id_scan_panel.dart';

class RegisterTravelerPage extends ConsumerStatefulWidget {
  const RegisterTravelerPage({super.key, this.google});
  final GoogleSelection? google;

  @override
  ConsumerState<RegisterTravelerPage> createState() =>
      _RegisterTravelerPageState();
}

class _RegisterTravelerPageState extends ConsumerState<RegisterTravelerPage> {
  final _formKey = GlobalKey<FormState>();
  final _errorKey = GlobalKey();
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
  RegistrationIssue? _error;
  final _fieldErrors = <RegistrationField, String>{};
  final _owner = Object();
  PendingRegistrationController? _registration;
  bool get _googleMode => widget.google != null;
  ApiException? _googleError;
  AuthAttempt? _googleAttempt;
  IdScanResult? _idScan;
  bool _scanRequired = false;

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
    _registration?.releaseStart(_owner);
    _googleAttempt?.cancel();
    if (_googleAttempt != null) widget.google?.flow?.close();
    _firstName.dispose();
    _lastName.dispose();
    _phone.dispose();
    _confirmation.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_idScan == null) {
      setState(() => _scanRequired = true);
      return;
    }
    if (_submitting || !validateRegistrationForm(_formKey.currentState!)) {
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
      _googleError = null;
      _fieldErrors.clear();
    });
    if (_googleMode) {
      await _submitGoogle(widget.google!);
      return;
    }
    final registration = ref.read(pendingRegistrationProvider.notifier);
    _registration = registration;
    final auth = ref.read(authRepositoryProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final opened = await registration.start(
      owner: _owner,
      role: RegistrationRole.traveler,
      email: _emailController.text.trim(),
      submit: () => auth.registerTraveler(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        firstNameArabic: _idScan!.firstNameArabic,
        lastNameArabic: _idScan!.lastNameArabic,
        phone: normalizedAlgerianPhone(_phone.text)!,
        dateOfBirth: calendarDate(_birthDate!),
        wilaya: _wilaya!,
        locale: locale,
      ),
    );
    if (!mounted) return;
    final failure = ref.read(pendingRegistrationProvider);
    setState(() {
      _submitting = false;
      if (!opened) {
        _error = failure.issue;
        _fieldErrors.addAll(failure.fieldErrors);
      }
    });
    if (opened) {
      _passwordController.clear();
      _confirmation.clear();
      context.push('/register/verify');
    } else if (_error != null) {
      scrollToRegistrationError(_errorKey);
    }
  }

  Future<void> _submitGoogle(GoogleSelection selection) async {
    final route = ModalRoute.of(context);
    final auth = ref.read(authRepositoryProvider);
    final google = ref.read(googleAuthProvider);
    final flow = selection.flow;
    final attempt = _googleAttempt = auth.beginAttempt(
      isCurrent: () =>
          mounted && route?.isCurrent == true && (flow?.isCurrent ?? true),
      onCommitted: flow?.keepSession,
    );
    try {
      final token = await google.idToken(selection);
      if (!attempt.isCurrent) return;
      final result = await auth.googleRegisterTraveler(
        idToken: token,
        attempt: attempt,
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        firstNameArabic: _idScan!.firstNameArabic,
        lastNameArabic: _idScan!.lastNameArabic,
        phone: normalizedAlgerianPhone(_phone.text)!,
        dateOfBirth: calendarDate(_birthDate!),
        wilaya: _wilaya!,
      );
      if (!mounted || result == null) return;
      ref.invalidate(identityProvider);
      ref.invalidate(travelerProfileProvider);
      ref.invalidate(myReservationsProvider);
      ref.invalidate(notificationsProvider);
    } on ApiException catch (error) {
      if (attempt.isCurrent) {
        setState(() {
          _googleError = error;
          _fieldErrors.addAll(registrationFieldErrors(error));
        });
      }
    } catch (_) {
      if (attempt.isCurrent) {
        setState(
          () => _googleError = const ApiException(
            'Choose your Google account again.',
            null,
            code: 'INVALID_GOOGLE_TOKEN',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
        if (_googleError != null) scrollToRegistrationError(_errorKey);
      }
    }
  }

  String? _fieldError(RegistrationField field) {
    final type = _fieldErrors[field];
    return type == null ? null : field.errorText(context, type);
  }

  void _clearFieldError(RegistrationField field) {
    if (_fieldErrors.containsKey(field)) {
      setState(() {
        _fieldErrors.remove(field);
        if (_fieldErrors.isEmpty) {
          _error = null;
          _googleError = null;
        }
      });
    }
  }

  Future<void> _scanCard() async {
    final scanned = await Navigator.of(
      context,
    ).push<IdScanResult>(MaterialPageRoute(builder: (_) => const IdScanPage()));
    if (!mounted || scanned == null) return;
    setState(() {
      _idScan = scanned;
      _scanRequired = false;
      _firstName.text = scanned.firstNameLatin;
      _lastName.text = scanned.lastNameLatin;
      _birthDate = scanned.dateOfBirth;
      if (scanned.residenceWilayaCode != null) {
        _wilaya = scanned.residenceWilayaCode;
      }
    });
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
    title: context.l10n.registrationTravelerDetails,
    form: Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null || _googleError != null) ...[
            Text(
              key: _errorKey,
              _googleError == null
                  ? registrationIssueText(context, _error!)
                  : googleRegistrationErrorText(context, _googleError!),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 16),
          ],
          RegistrationIdScanPanel(
            scan: _idScan,
            onScan: _submitting ? null : _scanCard,
            showRequired: _scanRequired,
          ),
          const SizedBox(height: 16),
          for (final (field, label, controller, hint) in [
            (
              RegistrationField.firstName,
              'First name',
              _firstName,
              AutofillHints.givenName,
            ),
            (
              RegistrationField.lastName,
              'Last name',
              _lastName,
              AutofillHints.familyName,
            ),
          ]) ...[
            TextFormField(
              controller: controller,
              enabled: !_submitting,
              readOnly: _idScan != null,
              onChanged: (_) {
                _clearFieldError(field);
                if (field == RegistrationField.firstName &&
                    _fieldErrors[RegistrationField.lastName] ==
                        'registration_full_name_too_long') {
                  _clearFieldError(RegistrationField.lastName);
                }
              },
              textCapitalization: TextCapitalization.words,
              autofillHints: [hint],
              decoration: InputDecoration(
                errorMaxLines: 3,
                labelText: translateUi(context, label),
                errorText: _fieldError(field),
                prefixIcon: const Icon(Icons.person_outline),
              ),
              validator: (v) {
                final value = (v ?? '').trim();
                if (!hasNameLetter(value)) {
                  return field == RegistrationField.firstName
                      ? context.l10n.enterFirstName
                      : context.l10n.enterLastName;
                }
                final length = field == RegistrationField.lastName
                    ? _firstName.text.trim().runes.length +
                          1 +
                          value.runes.length
                    : value.runes.length;
                if (length > 160) {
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
            enabled: !_submitting,
            onChanged: (_) => _clearFieldError(RegistrationField.email),
            readOnly: _googleMode,
            textDirection: TextDirection.ltr,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              errorMaxLines: 3,
              labelText: translateUi(context, 'Email address'),
              errorText: _fieldError(RegistrationField.email),
              prefixIcon: Icon(Icons.mail_outline),
            ),
            validator: (value) =>
                !_googleMode && !isRegistrationEmail(value ?? '')
                ? context.l10n.uiEnterAValidEmailAddress
                : null,
          ),
          const SizedBox(height: 16),
          TravelerContactFields(
            phone: _phone,
            birthDate: _birthDate,
            wilaya: _wilaya,
            minimumAge: minimumTravelerRegistrationAge,
            clock: ref.read(registrationClockProvider),
            enabled: !_submitting,
            birthDateEnabled: _idScan == null,
            phoneError: _fieldError(RegistrationField.phone),
            birthDateError: _fieldError(RegistrationField.birthDate),
            wilayaError: _fieldError(RegistrationField.homeWilaya),
            onPhoneChanged: (_) => _clearFieldError(RegistrationField.phone),
            onDate: (date) {
              setState(() => _birthDate = date);
              _clearFieldError(RegistrationField.birthDate);
            },
            onWilaya: (code) {
              setState(() => _wilaya = code);
              _clearFieldError(RegistrationField.homeWilaya);
            },
          ),
          const SizedBox(height: 16),
          if (!_googleMode) ...[
            TextFormField(
              controller: _passwordController,
              enabled: !_submitting,
              onChanged: (_) => _clearFieldError(RegistrationField.password),
              obscureText: !_showPassword,
              autofillHints: const [AutofillHints.newPassword],
              decoration: InputDecoration(
                errorMaxLines: 3,
                labelText: translateUi(context, 'Create password'),
                errorText: _fieldError(RegistrationField.password),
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
                  registrationPasswordError(context, value ?? ''),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirmation,
              enabled: !_submitting,
              obscureText: !_showPassword,
              autofillHints: const [AutofillHints.newPassword],
              decoration: InputDecoration(
                errorMaxLines: 3,
                labelText: translateUi(context, 'Confirm password'),
                prefixIcon: Icon(Icons.lock_outline),
              ),
              validator: (value) => registrationConfirmationError(
                context,
                value ?? '',
                _passwordController.text,
              ),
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
    footer: TextButton(
      onPressed: () => context.go('/auth-method?mode=signin'),
      child: const LocalizedText('Already have an account? Sign in'),
    ),
  );
}
