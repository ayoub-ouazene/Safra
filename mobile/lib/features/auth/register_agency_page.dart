import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';
import '../../l10n/l10n.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/email_registration_models.dart';
import '../../providers/api_providers.dart';
import '../profile/traveler_contact_fields.dart';
import '../../data/repositories/auth_repository.dart';
import '../../providers/notification_providers.dart';
import 'auth_layout.dart';
import 'pending_registration_controller.dart';
import 'registration_copy.dart';
import 'registration_validation.dart';
import 'google_auth_service.dart';
import '../../core/network/api_client.dart';
import 'id_scan_page.dart';
import 'id_scan_result.dart';
import 'registration_id_scan_panel.dart';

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
  RegistrationIssue? _error;
  final _fieldErrors = <RegistrationField, String>{};
  final _owner = Object();
  PendingRegistrationController? _registration;
  bool get _googleMode => widget.google != null;
  ApiException? _googleError;
  AuthAttempt? _googleAttempt;
  IdScanResult? _ownerScan;
  int _step = 0;
  bool _scanRequired = false;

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
    _registration?.releaseStart(_owner);
    _googleAttempt?.cancel();
    if (_googleAttempt != null) widget.google?.flow?.close();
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
    if (_submitting) return;
    if (_step == 0) {
      if (!validateRegistrationForm(_formKey.currentState!)) return;
      setState(() => _step = 1);
      return;
    }
    if (_ownerScan == null) {
      setState(() => _scanRequired = true);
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
      role: RegistrationRole.agency,
      email: _email.text.trim(),
      submit: () => auth.registerAgency(
        email: _email.text.trim(),
        password: _password.text,
        agencyName: _agencyName.text.trim(),
        ownerFirstNameLatin: _ownerScan!.firstNameLatin,
        ownerLastNameLatin: _ownerScan!.lastNameLatin,
        ownerFirstNameArabic: _ownerScan!.firstNameArabic,
        ownerLastNameArabic: _ownerScan!.lastNameArabic,
        ownerDateOfBirth: calendarDate(_ownerScan!.dateOfBirth),
        contactPhoneE164: normalizedAlgerianPhone(_phone.text)!,
        wilayaCode: _wilaya,
        city: _city.text.trim(),
        address: _address.text.trim(),
        description: _description.text.trim(),
        website: _website.text.trim(),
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
        if (_fieldErrors.isNotEmpty) _step = 0;
      }
    });
    if (opened) {
      _password.clear();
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
      final result = await auth.googleRegisterAgency(
        idToken: token,
        attempt: attempt,
        agencyName: _agencyName.text.trim(),
        ownerFirstNameLatin: _ownerScan!.firstNameLatin,
        ownerLastNameLatin: _ownerScan!.lastNameLatin,
        ownerFirstNameArabic: _ownerScan!.firstNameArabic,
        ownerLastNameArabic: _ownerScan!.lastNameArabic,
        ownerDateOfBirth: calendarDate(_ownerScan!.dateOfBirth),
        contactPhoneE164: normalizedAlgerianPhone(_phone.text)!,
        wilayaCode: _wilaya,
        city: _city.text.trim(),
        address: _address.text.trim(),
        description: _description.text.trim(),
        website: _website.text.trim(),
      );
      if (!mounted || result == null) return;
      ref.invalidate(notificationsProvider);
    } on ApiException catch (error) {
      if (attempt.isCurrent) {
        setState(() {
          _googleError = error;
          _fieldErrors.addAll(registrationFieldErrors(error));
          if (_fieldErrors.isNotEmpty) _step = 0;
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

  Future<void> _scanOwnerCard() async {
    final scanned = await Navigator.of(
      context,
    ).push<IdScanResult>(MaterialPageRoute(builder: (_) => const IdScanPage()));
    if (!mounted || scanned == null) return;
    setState(() {
      _ownerScan = scanned;
      _scanRequired = false;
    });
  }

  Widget _ownerStep(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_error != null || _googleError != null) ...[
        _ErrorText(
          key: _errorKey,
          message: _googleError == null
              ? registrationIssueText(context, _error!)
              : googleRegistrationErrorText(context, _googleError!),
        ),
        const SizedBox(height: 16),
      ],
      RegistrationIdScanPanel(
        scan: _ownerScan,
        onScan: _submitting ? null : _scanOwnerCard,
        showNames: true,
        showRequired: _scanRequired,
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
  );

  List<Widget> _wilayaFields(BuildContext context) {
    final catalog = ref.watch(residenceWilayasProvider);
    final wilayas = catalog.valueOrNull ?? const [];
    final wilayaAvailable = wilayas.any((wilaya) => wilaya.code == _wilaya);
    return [
      DropdownButtonFormField<String>(
        initialValue: wilayaAvailable ? _wilaya : null,
        isExpanded: true,
        decoration: InputDecoration(
          errorMaxLines: 3,
          labelText: translateUi(context, 'Wilaya'),
          errorText: _fieldError(RegistrationField.agencyWilaya),
        ),
        items: [
          DropdownMenuItem<String>(
            child: Text(context.l10n.registrationWilayaUnselected),
          ),
          for (final w in wilayas)
            DropdownMenuItem<String>(
              value: w.code,
              child: Text(w.localizedLabel(context)),
            ),
        ],
        validator: (_) => _wilaya != null && !wilayaAvailable
            ? context.l10n.uiChooseYourWilaya
            : null,
        onChanged: _submitting || wilayas.isEmpty
            ? null
            : (v) {
                setState(() => _wilaya = v);
                _clearFieldError(RegistrationField.agencyWilaya);
              },
      ),
      if (catalog.isLoading) const LinearProgressIndicator(),
      if (catalog.hasError)
        TextButton(
          onPressed: () => ref.invalidate(residenceWilayasProvider),
          child: const LocalizedText('Retry loading wilayas'),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _step == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && _step == 1 && !_submitting) {
        setState(() => _step = 0);
      }
    },
    child: AuthLayout(
      title: _step == 0
          ? context.l10n.registrationAgencyDetails
          : context.l10n.registrationAgencyOwner,
      onBack: _step == 1
          ? () {
              if (!_submitting) setState(() => _step = 0);
            }
          : null,
      form: _step == 0
          ? Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteractionIfError,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null || _googleError != null) ...[
                    _ErrorText(
                      key: _errorKey,
                      message: _googleError == null
                          ? registrationIssueText(context, _error!)
                          : googleRegistrationErrorText(context, _googleError!),
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    controller: _agencyName,
                    enabled: !_submitting,
                    onChanged: (_) =>
                        _clearFieldError(RegistrationField.agencyName),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      errorMaxLines: 3,
                      labelText: translateUi(context, 'Agency name'),
                      errorText: _fieldError(RegistrationField.agencyName),
                      prefixIcon: const Icon(Icons.business_outlined),
                    ),
                    validator: (value) {
                      final length = (value ?? '').trim().runes.length;
                      if (length == 0) {
                        return context.l10n.uiEnterYourAgencyName;
                      }
                      if (length > 180) {
                        return context.l10n.registrationAgencyNameTooLong;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phone,
                    enabled: !_submitting,
                    onChanged: (_) =>
                        _clearFieldError(RegistrationField.contactPhone),
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      errorMaxLines: 3,
                      labelText: translateUi(context, 'Contact phone'),
                      errorText: _fieldError(RegistrationField.contactPhone),
                      helperText: translateUi(context, '0555 12 34 56'),
                      prefixIcon: const Icon(Icons.phone_outlined),
                    ),
                    validator: (value) =>
                        value == null || normalizedAlgerianPhone(value) == null
                        ? translateUi(
                            context,
                            'Enter a valid Algerian phone number',
                          )
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    enabled: !_submitting,
                    onChanged: (_) => _clearFieldError(RegistrationField.email),
                    readOnly: _googleMode,
                    textDirection: TextDirection.ltr,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      errorMaxLines: 3,
                      labelText: translateUi(context, 'Email address'),
                      errorText: _fieldError(RegistrationField.email),
                      prefixIcon: const Icon(Icons.mail_outline),
                    ),
                    validator: (value) =>
                        !_googleMode && !isRegistrationEmail(value ?? '')
                        ? context.l10n.uiEnterAValidEmailAddress
                        : null,
                  ),
                  const SizedBox(height: 16),
                  if (!_googleMode) ...[
                    TextFormField(
                      controller: _password,
                      enabled: !_submitting,
                      onChanged: (_) =>
                          _clearFieldError(RegistrationField.password),
                      obscureText: !_showPassword,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        errorMaxLines: 3,
                        labelText: translateUi(context, 'Create password'),
                        errorText: _fieldError(RegistrationField.password),
                        helperText: translateUi(
                          context,
                          'At least 6 characters',
                        ),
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
                      decoration: InputDecoration(
                        errorMaxLines: 3,
                        labelText: translateUi(context, 'Confirm password'),
                      ),
                      validator: (value) => registrationConfirmationError(
                        context,
                        value ?? '',
                        _password.text,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  LocalizedText(
                    'Agency profile (optional)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  ..._wilayaFields(context),
                  for (final (field, controller, label) in [
                    (RegistrationField.city, _city, 'City'),
                    (RegistrationField.address, _address, 'Address'),
                    (
                      RegistrationField.description,
                      _description,
                      'Agency description',
                    ),
                    (RegistrationField.website, _website, 'Website'),
                  ]) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: controller,
                      enabled: !_submitting,
                      onChanged: (_) => _clearFieldError(field),
                      decoration: InputDecoration(
                        errorMaxLines: 3,
                        labelText: translateUi(context, label),
                        errorText: _fieldError(field),
                      ),
                      validator: field == RegistrationField.city
                          ? (value) => (value ?? '').trim().runes.length > 120
                                ? context.l10n.registrationCityTooLong
                                : null
                          : null,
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
                        : Text(context.l10n.idScanContinue),
                  ),
                ],
              ),
            )
          : _ownerStep(context),
      footer: Column(
        children: [
          TextButton(
            onPressed: () => context.go('/auth-method?mode=signin'),
            child: const LocalizedText('Already have an account? Sign in'),
          ),
        ],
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
