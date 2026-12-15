import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../app/dependencies.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
import '../../l10n/localized_text.dart';
import '../../l10n/translation_lookup.dart';
import 'auth_cubit.dart';
import 'auth_layout.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late final _auth = AuthCubit(context.read<AppServices>().auth);
  bool _showPassword = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _auth.close();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_auth.state.isSubmitting || !_formKey.currentState!.validate()) return;
    await _auth.signIn(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthCubit, AuthState>(
    bloc: _auth,
    builder: (context, state) => _form(context, state),
  );

  Widget _form(BuildContext context, AuthState state) => AuthLayout(
    eyebrow: 'YOUR SAFRA JOURNEY STARTS HERE',
    title: 'Welcome back',
    subtitle: 'Sign in to discover expeditions or manage the ones you publish.',
    form: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.errorMessage != null) ...[
            _ErrorBanner(message: state.errorMessage!),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: _emailController,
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
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: state.isSubmitting ? null : _submit,
            child: state.isSubmitting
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
          onPressed: () => context.go('/register'),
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
