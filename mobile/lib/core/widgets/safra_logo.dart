import 'package:flutter/material.dart';

import '../theme/safra_colors.dart';

class SafraLogo extends StatelessWidget {
  const SafraLogo({super.key, this.size = 52});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/branding/brand.png',
      width: size,
      height: size * 38 / 66,
      fit: BoxFit.contain,
      semanticLabel: 'Safra',
      errorBuilder: (context, error, stack) => SizedBox(
        width: size,
        height: size * 38 / 66,
        child: const Icon(Icons.travel_explore, color: SafraColors.primary),
      ),
    );
  }
}
