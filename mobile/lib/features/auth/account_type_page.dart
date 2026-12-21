import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';
import '../../l10n/l10n.dart';

import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_logo.dart';
import 'google_auth_service.dart';
import 'auth_atmosphere.dart';

class AccountTypePage extends StatelessWidget {
  const AccountTypePage({super.key, this.google});
  final GoogleSelection? google;

  @override
  Widget build(BuildContext context) {
    Future<void> choose(String role) async {
      final from = GoRouterState.of(context).uri.queryParameters['from'];
      final target = Uri(
        path: '/register/$role',
        queryParameters: from == null ? null : {'from': from},
      );
      await context.push(target.toString(), extra: google);
      if (context.mounted &&
          google?.flow?.isCurrent == false &&
          ModalRoute.of(context)?.isCurrent == true) {
        context.pop();
      }
    }

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AuthAtmosphere()),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                SafraSpacing.screen,
                24,
                SafraSpacing.screen,
                32,
              ),
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: translateUi(context, 'Back'),
                      onPressed: () =>
                          context.canPop() ? context.pop() : context.go('/'),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const Spacer(),
                    const SafraLogo(size: 96),
                    const Spacer(),
                    const SizedBox(width: 48),
                  ],
                ),
                SizedBox(
                  height: (MediaQuery.sizeOf(context).height * .055).clamp(
                    36.0,
                    56.0,
                  ),
                ),
                const LocalizedText(
                  'Create your Safra account',
                  style: SafraTypography.pageTitle,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                const LocalizedText(
                  'Choose the experience that fits your journey.',
                  style: SafraTypography.body,
                  textAlign: TextAlign.center,
                ),
                if (google != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    google!.email,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: SafraTypography.secondary,
                  ),
                ],
                const SizedBox(height: 28),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: _AccountTypeCard(
                      icon: Icons.explore_outlined,
                      title: 'Traveler',
                      description: 'Discover expeditions, book trips, manage reservations, and receive updates.',
                      onTap: () => choose('traveler'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: _AccountTypeCard(
                      icon: Icons.business_outlined,
                      title: 'Travel agency',
                      description: 'Create and publish expeditions, review reservations, and manage travelers.',
                      onTap: () => choose('agency'),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: TextButton(
                    onPressed: () => context.go('/auth-method?mode=signin'),
                    child: const LocalizedText(
                      'Already have an account? Sign in',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountTypeCard extends StatelessWidget {
  const _AccountTypeCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.l10n.createAccountType(translateUi(context, title)),
      child: Material(
        color: SafraColors.surface,
        elevation: 2,
        shadowColor: SafraColors.ink.withValues(alpha: .08),
        borderRadius: const BorderRadius.all(Radius.circular(20)),
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.all(Radius.circular(20)),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              border: Border.all(color: SafraColors.line),
              borderRadius: const BorderRadius.all(Radius.circular(20)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: SafraColors.sage,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: SafraColors.primary),
                ),
                const SizedBox(height: 14),
                LocalizedText(
                  title,
                  textAlign: TextAlign.center,
                  style: SafraTypography.cardTitle,
                ),
                const SizedBox(height: 6),
                LocalizedText(
                  description,
                  textAlign: TextAlign.center,
                  style: SafraTypography.secondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
