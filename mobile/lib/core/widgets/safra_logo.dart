import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SafraLogo extends StatelessWidget {
  const SafraLogo({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/branding/Safra_mini_logo.svg',
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticsLabel: 'Safra',
      placeholderBuilder: (context) => SizedBox.square(
        dimension: size,
        child: const Icon(Icons.travel_explore, color: Color(0xFF16806C)),
      ),
    );
  }
}
