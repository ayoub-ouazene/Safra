import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/safra_spacing.dart';

import '../theme/safra_colors.dart';
import '../theme/safra_typography.dart';
import 'safra_logo.dart';
import '../../l10n/l10n.dart';

class SafraPageHeader extends StatelessWidget {
  const SafraPageHeader({
    super.key,
    this.title,
    this.showBack = false,
    this.actions = const [],
    this.onBack,
    this.onLogoTap,
  });

  static const double height = 56;
  final List<Widget> actions;
  final VoidCallback? onBack;
  final VoidCallback? onLogoTap;

  final String? title;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return SizedBox(
      height: height,
      child: Row(
        children: [
          if (showBack)
            SizedBox(
              width: isRtl ? 82 : 72,
              child: TextButton.icon(
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back, size: 18),
                label: LocalizedText(context.l10n.back),
                style: TextButton.styleFrom(
                  foregroundColor: SafraColors.neutralText,
                  padding: EdgeInsets.zero,
                ),
              ),
            ),
          if (showBack)
            Expanded(
              child: LocalizedText(
                title ?? '',
                style: SafraTypography.sectionHeading,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            )
          else if (title != null)
            Expanded(
              child: LocalizedText(
                title!,
                style: SafraTypography.sectionHeading,
              ),
            )
          else
            const Spacer(),
          ...actions,
          SizedBox(
            width: showBack ? (isRtl ? 82 : 72) : 58,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: SafraLogo(size: 58, onTap: onLogoTap),
            ),
          ),
        ],
      ),
    );
  }
}

class SafraPageAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SafraPageAppBar({
    required this.title,
    this.showBack = true,
    this.actions = const [],
    this.onBack,
    this.fallbackPath,
    super.key,
  });

  final String title;
  final bool showBack;
  final List<Widget> actions;
  final VoidCallback? onBack;
  final String? fallbackPath;

  @override
  Size get preferredSize =>
      const Size.fromHeight(SafraSpacing.md + SafraPageHeader.height);

  @override
  Widget build(BuildContext context) {
    final path = GoRouter.maybeOf(context)
        ?.routeInformationProvider
        .value
        .uri
        .path;
    final onLogoTap =
        path != null && (path == '/traveler' || path.startsWith('/traveler/'))
        ? () => context.go('/traveler?tab=0')
        : null;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          SafraSpacing.screen,
          SafraSpacing.md,
          SafraSpacing.screen,
          0,
        ),
        child: SafraPageHeader(
          title: title,
          showBack: showBack,
          actions: actions,
          onLogoTap: onLogoTap,
          onBack:
              onBack ??
              (() {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else if (context.canPop()) {
                  context.pop();
                } else if (fallbackPath != null) {
                  context.go(fallbackPath!);
                }
              }),
        ),
      ),
    );
  }
}
