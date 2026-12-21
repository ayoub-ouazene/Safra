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
      backgroundColor: SafraColors.sage,
      body: Stack(
        children: [
          const Positioned(
            top: -110,
            right: -95,
            child: _BackgroundCircle(size: 290, color: Color(0xFFF2E5BD)),
          ),
          const Positioned(
            top: 260,
            left: -125,
            child: _BackgroundCircle(size: 265, color: Color(0xFFD5EAE1)),
          ),
          const Positioned(
            bottom: -155,
            right: -120,
            child: _BackgroundCircle(size: 330, color: Color(0xFFDCEFE7)),
          ),
          SafeArea(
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
                          duration: Duration(
                            milliseconds: reduceMotion ? 0 : 520,
                          ),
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
                        const Spacer(),
                        const SizedBox(height: 28),
                        ElevatedButton(
                          onPressed: () =>
                              context.push('/auth-method?mode=register'),
                          child: const LocalizedText('Create an account'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () =>
                              context.push('/auth-method?mode=signin'),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: SafraColors.surface,
                          ),
                          child: const LocalizedText('Sign in'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeHero extends StatelessWidget {
  const _WelcomeHero();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 44, 8, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: SafraLogo(size: 170)),
        const SizedBox(height: 34),
        Center(
          child: Container(
            width: 54,
            height: 4,
            decoration: BoxDecoration(
              color: SafraColors.goldenYellow,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        const SizedBox(height: 24),
        LocalizedText(
          'Discover and share your next expedition',
          textAlign: TextAlign.center,
          style: SafraTypography.pageTitle.copyWith(
            fontSize: 32,
            height: 1.18,
            fontWeight: FontWeight.w700,
            color: SafraColors.ink,
          ),
        ),
        const SizedBox(height: 18),
        const LocalizedText(
          'Travelers discover memorable trips. Agencies create and manage them. Safra brings both sides together across Algeria.',
          textAlign: TextAlign.center,
          style: SafraTypography.body,
        ),
      ],
    ),
  );
}

class _BackgroundCircle extends StatelessWidget {
  const _BackgroundCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    ),
  );
}
