import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/safra_spacing.dart';

import '../theme/safra_colors.dart';
import '../theme/safra_typography.dart';
import 'safra_logo.dart';

class SafraPageHeader extends StatelessWidget {
  const SafraPageHeader({
    super.key,
    this.title,
    this.showBack = false,
    this.actions = const [],
    this.onBack,
  });

  static const double height = 56;
  final List<Widget> actions;
  final VoidCallback? onBack;

  final String? title;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Row(
        children: [
          if (showBack)
            SizedBox(
              width: 72,
              child: TextButton.icon(
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('Back'),
                style: TextButton.styleFrom(
                  foregroundColor: SafraColors.neutralText,
                  padding: EdgeInsets.zero,
                ),
              ),
            ),
          if (showBack)
            Expanded(
              child: Text(
                title ?? '',
                style: SafraTypography.sectionHeading,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            )
          else if (title != null)
            Expanded(child: Text(title!, style: SafraTypography.sectionHeading))
          else
            const Spacer(),
          ...actions,
          SizedBox(
            width: showBack ? 72 : 58,
            child: const Align(
              alignment: Alignment.centerRight,
              child: SafraLogo(size: 58),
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
        onBack:
            onBack ??
            (() {
              if (context.canPop()) {
                context.pop();
              } else if (fallbackPath != null) {
                context.go(fallbackPath!);
              }
            }),
      ),
    ),
  );
}
