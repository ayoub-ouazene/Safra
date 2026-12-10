import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';
import '../../l10n/l10n.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_logo.dart';

class AccountTypePage extends StatelessWidget {
  const AccountTypePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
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
                  onPressed: () => context.go('/'),
                  icon: const Icon(Icons.arrow_back),
                ),
                const Spacer(),
                const SafraLogo(size: 96),
                const Spacer(),
                const SizedBox(width: 48),
              ],
            ),
            const SizedBox(height: 32),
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
            const SizedBox(height: 28),
            _AccountTypeCard(
              icon: Icons.explore_outlined,
              title: 'Traveler',
              description: 'Discover expeditions, book trips, manage reservations, and receive updates.',
              onTap: () => context.push('/register/traveler'),
            ),
            const SizedBox(height: 16),
            _AccountTypeCard(
              icon: Icons.business_outlined,
              title: 'Travel agency',
              description: 'Create and publish expeditions, review reservations, and manage travelers.',
              onTap: () => context.push('/register/agency'),
            ),
            const SizedBox(height: 24),
            Center(
              child: TextButton(
                onPressed: () => context.go('/login'),
                child: const LocalizedText('Already have an account? Sign in'),
              ),
            ),
          ],
        ),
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
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              border: Border.all(color: SafraColors.line),
              borderRadius: const BorderRadius.all(Radius.circular(14)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LocalizedText(title, style: SafraTypography.cardTitle),
                      const SizedBox(height: 6),
                      LocalizedText(
                        description,
                        style: SafraTypography.secondary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Icon(Icons.chevron_right, color: SafraColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
