import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';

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
  });

  static const double height = 56;
  final List<Widget> actions;
  final VoidCallback? onBack;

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
            child: const Align(
              alignment: AlignmentDirectional.centerEnd,
              child: SafraLogo(size: 58),
            ),
          ),
        ],
      ),
    );
  }
}
