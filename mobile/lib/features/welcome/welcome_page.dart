import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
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
              const Align(
                alignment: Alignment.centerLeft,
                child: SafraLogo(size: 38),
              ),
              const SizedBox(height: 72),
              Container(
                height: 220,
                decoration: BoxDecoration(
                  color: SafraColors.sage,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Center(
                  child: Image.asset(
                    'assets/branding/safra_mini_logo.png',
                    width: 116,
                    height: 116,
                  ),
                ),
              ),
              const SizedBox(height: 36),
              const Text(
                'Discover your next journey',
                style: SafraTypography.pageTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                'Explore memorable trips with trusted travel agencies across Algeria.',
                style: SafraTypography.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => context.go('/traveler'),
                child: const Text('Explore trips'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => context.push('/login'),
                child: const Text('I already have an account'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => context.push('/register'),
                child: const Text('Create a traveler account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
