import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/safra_colors.dart';
import '../../l10n/l10n.dart';

class SafraLogo extends StatelessWidget {
  const SafraLogo({super.key, this.size = 52, this.onTap});

  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final height = size * 94 / 144;
    return Semantics(
      button: onTap != null,
      image: onTap == null,
      label: context.l10n.uiSafra,
      child: InkWell(
        onTap: onTap,
        child: SvgPicture.asset(
          'assets/branding/safra_full_logo.svg',
          width: size,
          height: height,
          fit: BoxFit.contain,
          placeholderBuilder: (context) => SizedBox(
            width: size,
            height: height,
            child: const Center(
              child: Icon(Icons.travel_explore, color: SafraColors.primary),
            ),
          ),
        ),
      ),
    );
  }
}
