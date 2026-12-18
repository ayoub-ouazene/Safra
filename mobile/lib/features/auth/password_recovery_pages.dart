import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/session_gate.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
import '../../l10n/l10n.dart';
import 'auth_layout.dart';
import 'password_recovery_controller.dart';
import 'password_recovery_navigation.dart';
import 'registration_validation.dart';

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key, this.prefill});

  final PasswordRecoveryPrefill? prefill;

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _feedback = GlobalKey();
  final _flow = Object();
  late final _email = TextEditingController(text: widget.prefill?.email);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _leave(PasswordRecoveryController controller) {
    controller.cancel();
    if (widget.prefill != null && context.canPop()) {
      context.pop();
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = passwordRecoveryProvider(_flow);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final strings = context.l10n;
    final canSend = !state.busy && state.resendSeconds == 0;
    final emailError = state.issue == PasswordRecoveryIssue.invalidEmail;

    void submit() {
      if (!canSend || !validateRegistrationForm(_form.currentState!)) return;
      controller.requestLink(
        email: _email.text,
        locale: Localizations.localeOf(context).toLanguageTag(),
      );
    }

    ref.listen(provider, (previous, next) {
      if (!next.linkRequested || previous?.linkRequested == true) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final feedback = _feedback.currentContext;
        if (feedback != null) Scrollable.ensureVisible(feedback);
      });
    });

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) controller.cancel();
      },
      child: AuthLayout(
        headingIcon: Icons.mark_email_unread_outlined,
        title: strings.recoveryForgotTitle,
        subtitle: strings.recoveryForgotInstructions,
        onBack: () => _leave(controller),
        form: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const ValueKey('recovery-email'),
                controller: _email,
                enabled: !state.busy,
                textDirection: TextDirection.ltr,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: strings.uiEmailAddress,
                  prefixIcon: const Icon(Icons.mail_outline),
                ),
                forceErrorText: emailError
                    ? strings.uiEnterAValidEmailAddress
                    : null,
                validator: (value) => isRegistrationEmail(value ?? '')
                    ? null
                    : strings.uiEnterAValidEmailAddress,
                onChanged: (_) => controller.fieldChanged(),
                onFieldSubmitted: (_) => submit(),
              ),
              if (state.issue case final issue? when !emailError) ...[
                const SizedBox(height: 14),
                _RecoveryFeedback(_issueText(context, issue), error: true),
              ],
              if (state.linkRequested) ...[
                const SizedBox(height: 14),
                _RecoveryFeedback(
                  key: _feedback,
                  strings.recoveryLinkRequested,
                ),
              ],
              const SizedBox(height: 20),
              _RecoverySubmitButton(
                busy: state.busy,
                label: state.resendSeconds > 0
                    ? strings.recoveryResendIn(state.resendSeconds)
                    : strings.recoverySendLink,
                busyLabel: strings.recoverySending,
                onPressed: canSend ? submit : null,
              ),
            ],
          ),
        ),
        footer: TextButton(
          onPressed: () => _leave(controller),
          child: Text(strings.recoveryBackToSignIn),
        ),
      ),
    );
  }
}

class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key, required this.entry});

  final PasswordResetEntry entry;

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _flow = Object();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  String? _token;
  bool _showPassword = false;
  bool _showConfirmation = false;

  @override
  void initState() {
    super.initState();
    _token = widget.entry.takeToken();
  }

  @override
  void dispose() {
    _forgetCredentials();
    widget.entry.close();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _forgetCredentials() {
    _token = null;
    _password.clear();
    _confirmation.clear();
  }

  Future<void> _submit(PasswordRecoveryController controller) async {
    final token = _token;
    final form = _form.currentState;
    if (token == null || form == null || !validateRegistrationForm(form)) {
      return;
    }
    final route = ModalRoute.of(context);
    final completed = await controller.confirm(
      token: token,
      password: _password.text,
    );
    if (!mounted || !completed) return;
    _forgetCredentials();
    if (route?.isCurrent != true) return;

    final gate = ref.read(sessionGateProvider);
    if (gate.state == SessionState.traveler ||
        gate.state == SessionState.agency) {
      // Let the normal authenticated check recognize server-side revocation.
      await gate.check(keepCurrentState: true);
      if (!mounted || route?.isCurrent != true) return;
    }
    if (gate.state == SessionState.traveler ||
        gate.state == SessionState.agency) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.recoveryPasswordChanged)),
      );
    }
    context.go('/login?passwordResetComplete=1');
  }

  void _leave(
    PasswordRecoveryController controller, {
    bool requestLink = false,
  }) {
    controller.cancel();
    _forgetCredentials();
    if (requestLink) {
      context.go(forgotPasswordPath);
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = passwordRecoveryProvider(_flow);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final strings = context.l10n;
    final invalidLink =
        state.invalidLink || (_token == null && !state.resetComplete);
    final canSubmit = !state.busy && !state.resetComplete && !invalidLink;

    ref.listen(provider, (previous, next) {
      if (next.invalidLink && previous?.invalidLink != true) {
        _forgetCredentials();
      }
    });

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          controller.cancel();
          _forgetCredentials();
        }
      },
      child: AuthLayout(
        headingIcon: Icons.lock_reset_outlined,
        title: strings.recoveryResetTitle,
        subtitle: invalidLink
            ? strings.recoveryInvalidLinkInstructions
            : strings.recoveryResetInstructions,
        onBack: () => _leave(controller),
        form: invalidLink
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _RecoveryFeedback(strings.recoveryInvalidLink, error: true),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => _leave(controller, requestLink: true),
                    child: Text(
                      strings.recoveryRequestNewLink,
                      style: const TextStyle(fontFamily: 'Inter'),
                    ),
                  ),
                ],
              )
            : Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      key: const ValueKey('recovery-new-password'),
                      controller: _password,
                      enabled: canSubmit,
                      obscureText: !_showPassword,
                      autofillHints: null,
                      enableSuggestions: false,
                      autocorrect: false,
                      enableIMEPersonalizedLearning: false,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: strings.recoveryNewPassword,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _showPassword
                              ? strings.uiHidePassword
                              : strings.uiShowPassword,
                          onPressed: canSubmit
                              ? () => setState(
                                  () => _showPassword = !_showPassword,
                                )
                              : null,
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                      forceErrorText: state.passwordFieldError
                          ? _issueText(context, state.issue!)
                          : null,
                      validator: (value) =>
                          registrationPasswordError(context, value ?? ''),
                      onChanged: (_) => controller.fieldChanged(),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      key: const ValueKey('recovery-confirm-password'),
                      controller: _confirmation,
                      enabled: canSubmit,
                      obscureText: !_showConfirmation,
                      autofillHints: null,
                      enableSuggestions: false,
                      autocorrect: false,
                      enableIMEPersonalizedLearning: false,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: strings.recoveryConfirmPassword,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _showConfirmation
                              ? strings.recoveryHideConfirmation
                              : strings.recoveryShowConfirmation,
                          onPressed: canSubmit
                              ? () => setState(
                                  () => _showConfirmation = !_showConfirmation,
                                )
                              : null,
                          icon: Icon(
                            _showConfirmation
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                      validator: (value) => registrationConfirmationError(
                        context,
                        value ?? '',
                        _password.text,
                      ),
                      onFieldSubmitted: (_) {
                        if (canSubmit) _submit(controller);
                      },
                    ),
                    if (state.issue case final issue?
                        when !state.passwordFieldError) ...[
                      const SizedBox(height: 14),
                      _RecoveryFeedback(
                        _issueText(context, issue),
                        error: true,
                      ),
                    ],
                    const SizedBox(height: 20),
                    _RecoverySubmitButton(
                      busy: state.busy,
                      label: strings.recoveryResetAction,
                      busyLabel: strings.recoveryResetting,
                      onPressed: canSubmit ? () => _submit(controller) : null,
                    ),
                  ],
                ),
              ),
        footer: TextButton(
          onPressed: () => _leave(controller),
          child: Text(strings.recoveryBackToSignIn),
        ),
      ),
    );
  }
}

String _issueText(BuildContext context, PasswordRecoveryIssue issue) {
  final strings = context.l10n;
  return switch (issue) {
    PasswordRecoveryIssue.unavailable => strings.recoveryUnavailable,
    PasswordRecoveryIssue.network => strings.recoveryNetworkError,
    PasswordRecoveryIssue.invalidLink => strings.recoveryInvalidLink,
    PasswordRecoveryIssue.invalidEmail => strings.uiEnterAValidEmailAddress,
    PasswordRecoveryIssue.invalidPassword => strings.recoveryInvalidPassword,
    PasswordRecoveryIssue.shortPassword => strings.uiUseAtLeast6Characters,
    PasswordRecoveryIssue.longPassword => strings.uiUseAtMost128Characters,
    PasswordRecoveryIssue.invalidInput => strings.recoveryInvalidInput,
    PasswordRecoveryIssue.failed => strings.recoveryFailed,
  };
}

class _RecoveryFeedback extends StatelessWidget {
  const _RecoveryFeedback(this.message, {super.key, this.error = false});

  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: error
          ? SafraTypography.body.copyWith(color: SafraColors.error)
          : SafraTypography.body,
    ),
  );
}

class _RecoverySubmitButton extends StatelessWidget {
  const _RecoverySubmitButton({
    required this.busy,
    required this.label,
    required this.busyLabel,
    required this.onPressed,
  });

  final bool busy;
  final String label;
  final String busyLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => ElevatedButton(
    onPressed: onPressed,
    child: busy
        ? Semantics(
            liveRegion: true,
            child: Wrap(
              spacing: 10,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                Text(busyLabel, style: const TextStyle(fontFamily: 'Inter')),
              ],
            ),
          )
        : Text(label, style: const TextStyle(fontFamily: 'Inter')),
  );
}
