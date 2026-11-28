import 'package:flutter/material.dart';

import '../theme/safra_colors.dart';
import '../theme/safra_typography.dart';
import 'safra_logo.dart';

class SafraPageHeader extends StatelessWidget {
  const SafraPageHeader({super.key, this.title, this.showBack = false});

  final String? title;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          if (showBack)
            SizedBox(
              width: 88,
              child: TextButton.icon(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('Back'),
                style: TextButton.styleFrom(
                  foregroundColor: SafraColors.ink,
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
          SizedBox(
            width: showBack ? 88 : 40,
            child: const Align(
              alignment: Alignment.centerRight,
              child: SafraLogo(size: 34),
            ),
          ),
        ],
      ),
    );
  }
}
