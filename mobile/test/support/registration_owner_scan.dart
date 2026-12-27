import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/auth/id_scan_page.dart';
import 'package:mobile/features/auth/id_scan_result.dart';
import 'package:mobile/features/auth/registration_id_scan_panel.dart';

import 'auth_animation.dart';

Future<void> completeTestOwnerScan(WidgetTester tester) async {
  final panel = tester.widget<RegistrationIdScanPanel>(find.byType(RegistrationIdScanPanel));
  if (panel.scan != null) return;
  panel.onScan!();
  await advanceAuthAnimations(tester);
  Navigator.of(tester.element(find.byType(IdScanPage))).pop(IdScanResult(
    firstNameLatin: 'Sample', lastNameLatin: 'Owner',
    firstNameArabic: 'مثال', lastNameArabic: 'مالك',
    dateOfBirth: DateTime(1990), expiryDate: DateTime(2030),
  ));
  await advanceAuthAnimations(tester);
}
