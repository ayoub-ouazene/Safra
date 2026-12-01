import 'package:flutter/material.dart';

import 'safra_colors.dart';

abstract final class SafraTypography {
  static const pageTitle = TextStyle(
    fontSize: 24,
    height: 1.2,
    fontWeight: FontWeight.w600,
  );
  static const sectionHeading = TextStyle(
    fontSize: 18,
    height: 1.3,
    fontWeight: FontWeight.w600,
  );
  static const cardTitle = TextStyle(
    fontSize: 16,
    height: 1.3,
    fontWeight: FontWeight.w600,
  );
  static const body = TextStyle(
    fontSize: 15,
    height: 1.45,
    fontWeight: FontWeight.w400,
  );
  static const secondary = TextStyle(
    color: SafraColors.muted,
    fontSize: 13,
    height: 1.4,
    fontWeight: FontWeight.w400,
  );
  static const caption = TextStyle(
    color: SafraColors.muted,
    fontSize: 12,
    height: 1.35,
    fontWeight: FontWeight.w400,
  );
  static const button = TextStyle(
    fontSize: 15,
    height: 1.2,
    fontWeight: FontWeight.w600,
  );
}
