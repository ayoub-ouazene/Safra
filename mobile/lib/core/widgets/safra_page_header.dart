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
    this.fallbackPath,
  });

  static const double height = 56;
  final List<Widget> actions;
  final VoidCallback? onBack;
  final String? fallbackPath;

  final String? title;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final route = ModalRoute.of(context);
    final router = GoRouter.maybeOf(context);
    final useFallback =
        showBack &&
        onBack == null &&
        fallbackPath != null &&
        router != null &&
        route?.isFirst == true;
    final header = SizedBox(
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
            child: const Align(
              alignment: AlignmentDirectional.centerEnd,
              child: SafraLogo(size: 58),
            ),
          ),
        ],
      ),
    );
    if (!useFallback) return header;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && route!.isCurrent) router.go(fallbackPath!);
      },
      child: header,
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
  Widget build(BuildContext context) => SafeArea(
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
        onBack: onBack,
        fallbackPath: fallbackPath,
      ),
    ),
  );
}
