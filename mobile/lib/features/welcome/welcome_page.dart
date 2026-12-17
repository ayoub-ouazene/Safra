import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_logo.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            SafraSpacing.screen,
            24,
            SafraSpacing.screen,
            32,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 28),
              Align(
                alignment: Alignment.center,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: SafraColors.warmSand,
                    borderRadius: SafraShapes.cardRadius,
                    border: Border.all(
                      color: SafraColors.goldenYellow.withAlpha(45),
                    ),
                  ),
                  child: const SafraLogo(size: 156),
                ),
              ),
              const SizedBox(height: 32),
              const LocalizedText(
                'Discover and share your next expedition',
                style: SafraTypography.pageTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const LocalizedText(
                'Travelers discover memorable trips. Agencies create and manage them. Safra brings both sides together across Algeria.',
                style: SafraTypography.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => context.push('/auth-method?mode=register'),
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
    );
  }
}
