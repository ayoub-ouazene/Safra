import 'package:flutter/material.dart';

import '../theme/safra_colors.dart';

class SafraLogo extends StatelessWidget {
  const SafraLogo({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/branding/safra_mini_logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticLabel: 'Safra',
      errorBuilder: (context, error, stack) => SizedBox.square(
        dimension: size,
        child: const Icon(Icons.travel_explore, color: SafraColors.primary),
      ),
    );
  }
}
