import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/connectivity_service.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
import '../../data/models/email_registration_models.dart';
import '../../l10n/l10n.dart';
import 'auth_layout.dart';
import 'pending_registration_controller.dart';
import 'registration_copy.dart';

class VerifyEmailPage extends ConsumerStatefulWidget {
  const VerifyEmailPage({super.key});

  @override
  ConsumerState<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends ConsumerState<VerifyEmailPage>
    with WidgetsBindingObserver {
  final _code = TextEditingController();
  Timer? _ticker;
  bool _goingToLogin = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(pendingRegistrationProvider.notifier).consumeResume();
      }
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      ref.read(pendingRegistrationProvider.notifier).tick();
      setState(() {});
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(pendingRegistrationProvider.notifier).refresh());
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _code.dispose();
    super.dispose();
  }

  void _leave(RegistrationRole? role) {
    ref.read(pendingRegistrationProvider.notifier).abandon();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(role?.formPath ?? '/register');
    }
  }

  void _signIn() => context.go('/login?registrationComplete=1');

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(pendingRegistrationProvider);
    final controller = ref.read(pendingRegistrationProvider.notifier);
    final offline =
        ref.watch(connectionStatusProvider) == SafraConnection.offline;
    final strings = context.l10n;
    ref.listen(pendingRegistrationProvider, (previous, next) {
      if (previous?.status?.challenge?.id != next.status?.challenge?.id) {
        _code.clear();
      }
    });
    ref.listen(connectionStatusProvider, (previous, next) {
      if ((previous == SafraConnection.offline ||
              previous == SafraConnection.backendUnavailable) &&
          (next == SafraConnection.online || next == SafraConnection.syncing)) {
        unawaited(controller.refresh());
      }
    });

    if (state.signInRequired && !_goingToLogin) {
      _goingToLogin = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ref.read(pendingRegistrationProvider).signInRequired) {
          _signIn();
        }
      });
    }
    final challenge = state.status?.challenge;
    final resendAfter = challenge?.resendAfter;
    final now = controller.now;
    final retryAt = state.retryAt;
    final waitUntil =
        retryAt != null && (resendAfter == null || retryAt.isAfter(resendAfter))
        ? retryAt
        : resendAfter;
    final seconds = waitUntil == null || !waitUntil.isAfter(now)
        ? 0
        : (waitUntil.difference(now).inMilliseconds / 1000).ceil();
    final terminal = switch (state.phase) {
      RegistrationPhase.expired =>
        state.issue == RegistrationIssue.missing
            ? strings.registrationNotFound
            : strings.registrationExpired,
      RegistrationPhase.cancelled => strings.registrationCancelled,
      RegistrationPhase.completed =>
        state.signInRequired
            ? strings.registrationCompleted
            : strings.registrationVerified,
      RegistrationPhase.idle => strings.registrationNotFound,
      _ => null,
    };
    final progress = switch (state.phase) {
      RegistrationPhase.verifying => strings.registrationVerifying,
      RegistrationPhase.resending => strings.registrationSending,
      RegistrationPhase.restoring ||
      RegistrationPhase.refreshing => strings.registrationChecking,
      _ => null,
    };
    final delivery = switch (challenge?.delivery) {
      RegistrationDelivery.accepted => strings.registrationAccepted,
      RegistrationDelivery.pending => strings.registrationPending,
      RegistrationDelivery.failed => strings.registrationDeliveryFailed,
      RegistrationDelivery.uncertain => strings.registrationDeliveryUncertain,
      null =>
        state.status != null ? strings.registrationChallengeMissing : null,
    };
    final issue = offline && terminal == null
        ? strings.registrationOffline
        : state.issue == null
        ? null
        : registrationIssueText(context, state.issue!);
    final canVerify = controller.canVerify && _code.text.length == 6;

    return PopScope(
      canPop: Navigator.of(context).canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(state.role);
      },
      child: AuthLayout(
        headingIcon: Icons.mark_email_unread_outlined,
        title: strings.registrationVerifyTitle,
        subtitle: strings.registrationVerifySubtitle,
        onBack: () => _leave(state.role),
        form: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.maskedEmail case final masked?
                when masked.isNotEmpty) ...[
              Text(
                masked,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.start,
                style: SafraTypography.cardTitle,
              ),
              const SizedBox(height: 10),
            ],
            if (terminal != null)
              Text(terminal, style: SafraTypography.body)
            else if (delivery != null)
              Text(delivery, style: SafraTypography.body),
            if (issue != null && issue != terminal) ...[
              const SizedBox(height: 10),
              Semantics(
                liveRegion: true,
                child: Text(
                  issue,
                  style: SafraTypography.body.copyWith(
                    color: SafraColors.error,
                  ),
                ),
              ),
            ],
            if (progress != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(progress, style: SafraTypography.secondary),
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(semanticsLabel: progress),
            ],
            if (terminal == null && challenge?.canVerify == true) ...[
              const SizedBox(height: 18),
              TextFormField(
                key: const ValueKey('registration-otp'),
                controller: _code,
                enabled: !state.busy && !offline,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: SafraTypography.pageTitle.copyWith(letterSpacing: 5),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                autocorrect: false,
                enableSuggestions: false,
                inputFormatters: [
                  TextInputFormatter.withFunction(
                    (oldValue, newValue) => newValue.copyWith(
                      text: newValue.text.replaceAllMapped(RegExp('[٠-٩۰-۹]'), (
                        match,
                      ) {
                        final unit = match[0]!.codeUnitAt(0);
                        return (unit - (unit < 0x06f0 ? 0x0660 : 0x06f0))
                            .toString();
                      }),
                    ),
                  ),
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                decoration: InputDecoration(
                  labelText: strings.registrationOtpLabel,
                ),
                onChanged: (_) => setState(() {}),
                onFieldSubmitted: (value) {
                  if (canVerify) unawaited(controller.verify(value));
                },
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: canVerify
                    ? () {
                        FocusScope.of(context).unfocus();
                        unawaited(controller.verify(_code.text));
                      }
                    : null,
                child: Text(
                  strings.registrationVerifyAction,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: 'Inter'),
                ),
              ),
            ],
            if (terminal == null && state.status != null) ...[
              const SizedBox(height: 6),
              TextButton(
                onPressed: controller.canResend ? controller.resend : null,
                child: Text(
                  seconds > 0
                      ? strings.registrationCountdown(seconds)
                      : challenge == null
                      ? strings.registrationSend
                      : strings.registrationResend,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            if (terminal == null &&
                !state.busy &&
                (state.phase == RegistrationPhase.recoverable ||
                    challenge?.delivery == RegistrationDelivery.pending))
              TextButton(
                onPressed: offline ? null : controller.refresh,
                child: Text(
                  strings.registrationRefresh,
                  textAlign: TextAlign.center,
                ),
              ),
            if (state.signInRequired)
              ElevatedButton(
                onPressed: _signIn,
                child: Text(strings.registrationSignIn),
              ),
          ],
        ),
        footer: state.phase == RegistrationPhase.completed
            ? null
            : TextButton(
                onPressed: () => _leave(state.role),
                child: Text(
                  terminal == null
                      ? strings.registrationChangeEmail
                      : strings.registrationRestart,
                ),
              ),
      ),
    );
  }
}
