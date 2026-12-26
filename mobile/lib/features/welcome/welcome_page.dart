import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_logo.dart';
import '../../l10n/localized_text.dart';
import '../../l10n/l10n.dart';
import '../auth/auth_atmosphere.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AuthAtmosphere()),
          if (!reduceMotion) const Positioned.fill(child: _WelcomeMotion()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  SafraSpacing.screen,
                  20,
                  SafraSpacing.screen,
                  32,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 460,
                      minHeight: (constraints.maxHeight - 52).clamp(
                        0.0,
                        double.infinity,
                      ),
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
                          ElevatedButton.icon(
                            icon: const Icon(Icons.explore_outlined, size: 20),
                            onPressed: () => context.push('/guest'),
                            label: Text(
                              context.l10n.guestExploreTrips,
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: () => context.push('/register'),
                            child: const LocalizedText('Create an account'),
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: () =>
                                context.push('/auth-method?mode=signin'),
                            style: TextButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                            child: const LocalizedText('Sign in'),
                          ),
                          if (kDebugMode)
                            TextButton.icon(
                              onPressed: () =>
                                  context.push('/reminder-preview'),
                              icon: const Icon(
                                Icons.science_outlined,
                                size: 17,
                              ),
                              label: Text(context.l10n.reminderPreviewTitle),
                            ),
                        ],
                      ),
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

class _WelcomeMotion extends StatefulWidget {
  const _WelcomeMotion();

  @override
  State<_WelcomeMotion> createState() => _WelcomeMotionState();
}

class _WelcomeMotionState extends State<_WelcomeMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: AnimatedBuilder(
        animation: _drift,
        builder: (context, _) {
          final progress = Curves.easeInOut.transform(_drift.value);
          return Stack(
            children: [
              Align(
                alignment: const Alignment(1.35, -.76),
                child: Transform.translate(
                  offset: Offset(-18 * progress, 14 * progress),
                  child: Container(
                    width: 178,
                    height: 178,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: SafraColors.goldenYellow.withValues(alpha: .22),
                      ),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: const Alignment(-1.35, .62),
                child: Transform.translate(
                  offset: Offset(14 * progress, -18 * progress),
                  child: Container(
                    width: 126,
                    height: 126,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: SafraColors.primary.withValues(alpha: .17),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _WelcomeHero extends StatelessWidget {
  const _WelcomeHero();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      8,
      MediaQuery.sizeOf(context).height < 700 ? 16 : 44,
      8,
      0,
    ),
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
