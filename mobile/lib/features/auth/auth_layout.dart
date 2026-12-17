import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_logo.dart';

class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.form,
    this.footer,
    this.headingIcon,
    this.onBack,
  });

  final String? eyebrow;
  final String title;
  final String subtitle;
  final Widget form;
  final Widget? footer;
  final IconData? headingIcon;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: SafraSpacing.screen,
            vertical: 24,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 440,
                minHeight: (constraints.maxHeight - 48).clamp(
                  0,
                  double.infinity,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: translateUi(context, 'Back'),
                        onPressed:
                            onBack ??
                            () {
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              } else {
                                GoRouter.maybeOf(context)?.go('/');
                              }
                            },
                        icon: const Icon(Icons.arrow_back),
                      ),
                      const Spacer(),
                      const SafraLogo(size: 104),
                      const Spacer(),
                      const SizedBox(width: 48),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (eyebrow != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: SafraColors.softGold,
                        borderRadius: SafraShapes.cardRadius,
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 25,
                            backgroundColor: SafraColors.softGold,
                            child: Icon(
                              Icons.explore_outlined,
                              color: SafraColors.noticeText,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: LocalizedText(
                              eyebrow!,
                              style: SafraTypography.cardTitle,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (headingIcon != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: CircleAvatar(
                        radius: 28,
                        backgroundColor: SafraColors.softGold,
                        child: Icon(
                          headingIcon,
                          color: SafraColors.noticeText,
                          size: 28,
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  LocalizedText(title, style: SafraTypography.pageTitle),
                  const SizedBox(height: 8),
                  LocalizedText(subtitle, style: SafraTypography.body),
                  const SizedBox(height: 20),
                  Material(
                    color: SafraColors.surface,
                    borderRadius: SafraShapes.cardRadius,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        border: Border.fromBorderSide(SafraShapes.border),
                        borderRadius: SafraShapes.cardRadius,
                      ),
                      child: form,
                    ),
                  ),
                  if (footer != null) ...[const SizedBox(height: 20), footer!],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
