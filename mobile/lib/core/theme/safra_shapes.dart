import 'package:flutter/material.dart';

import 'safra_colors.dart';

abstract final class SafraShapes {
  static const cardRadius = BorderRadius.all(Radius.circular(12));
  static const buttonRadius = BorderRadius.all(Radius.circular(10));
  static const badgeRadius = BorderRadius.all(Radius.circular(8));
  static const fieldRadius = BorderRadius.all(Radius.circular(10));
  static const border = BorderSide(color: SafraColors.line);
}
