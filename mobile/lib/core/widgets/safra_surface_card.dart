import 'package:flutter/material.dart';

import '../theme/safra_colors.dart';
import '../theme/safra_shapes.dart';

class SafraSurfaceCard extends StatelessWidget {
  const SafraSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? SafraColors.surface,
        borderRadius: SafraShapes.cardRadius,
        border: const Border.fromBorderSide(SafraShapes.border),
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Material(
      color: color ?? SafraColors.surface,
      borderRadius: SafraShapes.cardRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: SafraShapes.cardRadius,
        child: card,
      ),
    );
  }
}
