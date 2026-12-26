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
import 'auth_layout.dart' show authHeadingGap;

class AccountTypePage extends StatelessWidget {
  const AccountTypePage({super.key, this.google, this.returnPath});
  final String? returnPath;
  final GoogleSelection? google;

  @override
  Widget build(BuildContext context) {
    Future<void> choose(String role) async {
      final target = Uri(
        path: google == null ? '/auth-method' : '/register/$role',
        queryParameters: {
          if (google == null) 'mode': 'register',
          if (google == null) 'role': role,
          'from': ?returnPath,
        },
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
                    const SafraLogo(size: 104),
                    const Spacer(),
                    const SizedBox(width: 48),
                  ],
                ),
                SizedBox(
                  height: authHeadingGap(MediaQuery.sizeOf(context).height),
                ),
                LocalizedText(
                  context.l10n.registrationAccountTypeTitle,
                  style: SafraTypography.pageTitle.copyWith(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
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
                      icon: Icons.storefront_outlined,
                      agency: true,
                      title: 'Travel agency',
                      description: 'Create and publish expeditions, review reservations, and manage travelers.',
                      onTap: () => choose('agency'),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: TextButton(
                    onPressed: () => context.go(
                      Uri(
                        path: '/auth-method',
                        queryParameters: {'mode': 'signin', 'from': ?returnPath},
                      ).toString(),
                    ),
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
    this.agency = false,
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final bool agency;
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
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
                  decoration: BoxDecoration(
                    color: agency ? SafraColors.softGold : SafraColors.sage,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: agency
                        ? SafraColors.noticeText
                        : SafraColors.primary,
                  ),
                ),
                const SizedBox(height: 10),
                LocalizedText(
                  title,
                  textAlign: TextAlign.center,
                  style: SafraTypography.cardTitle.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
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
