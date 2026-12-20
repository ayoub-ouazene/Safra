import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_logo.dart';
import '../../l10n/localized_text.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              SafraSpacing.screen,
              20,
              SafraSpacing.screen,
              32,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 52,
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
                      duration: Duration(milliseconds: reduceMotion ? 0 : 520),
                      curve: Curves.easeOutCubic,
                      builder: (context, progress, child) => Opacity(
                        opacity: progress,
                        child: Transform.translate(
                          offset: Offset(0, 16 * (1 - progress)),
                          child: child,
                        ),
                      ),
                      child: const _WelcomeHero(),
                    ),
                    const SizedBox(height: 26),
                    const LocalizedText(
                      'Travelers discover memorable trips. Agencies create and manage them. Safra brings both sides together across Algeria.',
                      textAlign: TextAlign.center,
                      style: SafraTypography.body,
                    ),
                    const Spacer(),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: () =>
                          context.push('/auth-method?mode=register'),
                      child: const LocalizedText('Create an account'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => context.push('/auth-method?mode=signin'),
                      child: const LocalizedText('Sign in'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeHero extends StatelessWidget {
  const _WelcomeHero();

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(30),
    child: ColoredBox(
      color: SafraColors.sage,
      child: Stack(
        children: [
          PositionedDirectional(
            top: -82,
            end: -66,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: SafraColors.primary.withValues(alpha: .12),
                  width: 28,
                ),
              ),
            ),
          ),
          PositionedDirectional(
            bottom: -88,
            start: -86,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: SafraColors.goldenYellow.withValues(alpha: .12),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 42, 24, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: SafraLogo(size: 164)),
                const SizedBox(height: 35),
                Center(
                  child: Container(
                    width: 48,
                    height: 4,
                    decoration: BoxDecoration(
                      color: SafraColors.goldenYellow,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                LocalizedText(
                  'Discover and share your next expedition',
                  textAlign: TextAlign.center,
                  style: SafraTypography.pageTitle.copyWith(
                    fontSize: 30,
                    height: 1.18,
                    fontWeight: FontWeight.w700,
                    color: SafraColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
