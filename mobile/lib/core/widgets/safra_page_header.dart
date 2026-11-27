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
      height: 48,
      child: Row(
        children: [
          if (showBack)
            IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back, color: SafraColors.ink),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 32, height: 40),
              tooltip: 'Back',
            ),
          if (title != null)
            Text(title!, style: SafraTypography.sectionHeading),
          const Spacer(),
          const SafraLogo(size: 34),
        ],
      ),
    );
  }
}
