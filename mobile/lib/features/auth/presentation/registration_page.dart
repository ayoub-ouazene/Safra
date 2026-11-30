import 'package:flutter/material.dart';

import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_typography.dart';
import 'auth_shell.dart';

enum RegistrationType { traveler, agency }

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({required this.type, super.key});

  final RegistrationType type;

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _licenseController = TextEditingController();
  final _locationController = TextEditingController();
  bool _obscurePassword = true;
  bool _agreed = false;
  String _departureWilaya = '16 - Algiers';

  bool get _isTraveler => widget.type == RegistrationType.traveler;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _licenseController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = _isTraveler ? 'Create Account' : 'Register Agency';
    return AuthShell(
      title: title,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Text(
              _isTraveler
                  ? 'Join Safra as a Traveler'
                  : 'Agency Profile Registration',
              style: SafraTypography.pageTitle,
            ),
            const SizedBox(height: 8),
            Text(
              _isTraveler
                  ? 'Basic personal information to submit trip requests.'
                  : 'Join Safra to publish domestic trips and receive requests.',
              style: SafraTypography.body,
            ),
            const SizedBox(height: 28),
            AuthFieldLabel(
              label: _isTraveler ? 'Full Name' : 'Agency / Operator Name',
              child: TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: _isTraveler
                      ? 'Your full name'
                      : 'Nomad Algeria SARL',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return _isTraveler
                        ? 'Enter your full name'
                        : 'Enter your agency name';
                  }
                  return null;
                },
              ),
            ),
            if (_isTraveler) ...[
              const SizedBox(height: 16),
              AuthFieldLabel(
                label: 'Departure Base / Wilaya',
                child: DropdownButtonFormField<String>(
                  initialValue: _departureWilaya,
                  decoration: const InputDecoration(),
                  items: const [
                    DropdownMenuItem(
                      value: '16 - Algiers',
                      child: Text('16 - Algiers'),
                    ),
                    DropdownMenuItem(
                      value: '31 - Oran',
                      child: Text('31 - Oran'),
                    ),
                    DropdownMenuItem(
                      value: '25 - Constantine',
                      child: Text('25 - Constantine'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _departureWilaya = value);
                  },
                ),
              ),
            ],
            const SizedBox(height: 16),
            AuthFieldLabel(
              label: _isTraveler ? 'Phone Number' : 'Contact Phone Number',
              child: TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  hintText: '+213 550 12 34 56',
                ),
                validator: (value) {
                  final phone = value?.trim() ?? '';
                  if (phone.isEmpty) return 'Enter a phone number';
                  if (!phone.startsWith('+') || phone.length < 8) {
                    return 'Use international format';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: 16),
            AuthFieldLabel(
              label: _isTraveler ? 'Email Address' : 'Official Email',
              child: TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  hintText: _isTraveler
                      ? 'name@example.com'
                      : 'contact@nomadalgeria.com',
                ),
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (email.isEmpty) return 'Enter an email address';
                  if (!email.contains('@') ||
                      email.startsWith('@') ||
                      email.endsWith('@')) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
            ),
            if (!_isTraveler) ...[
              const SizedBox(height: 16),
              AuthFieldLabel(
                label: 'Location (Wilaya & City)',
                child: TextFormField(
                  controller: _locationController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: '31 - Oran, Centre-ville',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter the agency location'
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              AuthFieldLabel(
                label: 'Tourism License Number',
                child: TextFormField(
                  controller: _licenseController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'Licence 08-DZ-2024',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter the tourism license number'
                      : null,
                ),
              ),
            ],
            const SizedBox(height: 16),
            AuthFieldLabel(
              label: 'Password',
              child: TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  hintText: _isTraveler
                      ? 'Create secure password'
                      : 'Create agency password',
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword
                        ? 'Show password'
                        : 'Hide password',
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.length < 12) {
                    return 'Password must be at least 12 characters';
                  }
                  return null;
                },
              ),
            ),
            if (_isTraveler) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Checkbox(
                    value: _agreed,
                    activeColor: SafraColors.primary,
                    onChanged: (value) =>
                        setState(() => _agreed = value ?? false),
                  ),
                  const Expanded(
                    child: Text(
                      'I agree to the Safra domestic travel charter.',
                      style: SafraTypography.secondary,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _submit,
              child: Text(
                _isTraveler
                    ? 'Create Traveler Account'
                    : 'Create Agency Account',
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_isTraveler && !_agreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please agree to the Safra domestic travel charter'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Account details validated'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
