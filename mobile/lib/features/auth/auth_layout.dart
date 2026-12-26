import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_logo.dart';
import 'auth_atmosphere.dart';

class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    this.eyebrow,
    required this.title,
    this.subtitle,
    required this.form,
    this.footer,
    this.headingIcon,
    this.onBack,
  });

  final String? eyebrow;
  final String title;
  final String? subtitle;
  final Widget form;
  final Widget? footer;
  final IconData? headingIcon;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        const Positioned.fill(child: AuthAtmosphere()),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                      SizedBox(height: authHeadingGap(constraints.maxHeight)),
                      if (eyebrow != null) ...[
                        Align(
                          alignment: Alignment.center,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: SafraColors.sage,
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.explore_outlined,
                                  size: 18,
                                  color: SafraColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: LocalizedText(
                                    eyebrow!,
                                    style: SafraTypography.secondary.copyWith(
                                      color: SafraColors.primary,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: .2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ] else if (headingIcon != null) ...[
                        Align(
                          alignment: Alignment.center,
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
                        const SizedBox(height: 18),
                      ],
                      LocalizedText(
                        title,
                        textAlign: TextAlign.center,
                        style: SafraTypography.pageTitle.copyWith(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: SafraColors.ink,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        LocalizedText(
                          subtitle!,
                          textAlign: TextAlign.center,
                          style: SafraTypography.body.copyWith(
                            color: SafraColors.muted,
                            height: 1.45,
                          ),
                        ),
                      ],
                      const SizedBox(height: 28),
                      Material(
                        color: SafraColors.surface,
                        elevation: 2,
                        shadowColor: SafraColors.ink.withValues(alpha: .08),
                        borderRadius: BorderRadius.circular(22),
                        child: Container(
                          padding: EdgeInsets.all(
                            constraints.maxWidth < 370 ? 16 : 20,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: SafraColors.line),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: form,
                        ),
                      ),
                      if (footer != null) ...[
                        const SizedBox(height: 24),
                        Center(child: footer!),
                      ],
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

double authHeadingGap(double height) => (height * .24 - 120).clamp(18.0, 88.0);
