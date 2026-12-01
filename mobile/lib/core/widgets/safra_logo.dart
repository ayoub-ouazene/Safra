import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/safra_colors.dart';

class SafraLogo extends StatelessWidget {
  const SafraLogo({super.key, this.size = 52});

  final double size;

  @override
  Widget build(BuildContext context) {
    final height = size * 94 / 144;
    return Semantics(
      image: true,
      label: 'Safra',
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
    );
  }
}
