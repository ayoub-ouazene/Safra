import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';

Future<bool> showWithdrawReservationDialog(
  BuildContext context, {
  required bool confirmed,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: LocalizedText(
        confirmed ? 'Request Cancellation?' : 'Withdraw Reservation?',
      ),
      content: LocalizedText(
        confirmed
            ? 'Your reservation will stay confirmed until the agency approves your cancellation request.'
            : 'This reservation will be cancelled immediately and cannot be restored.',
        style: SafraTypography.body,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const LocalizedText('Keep Reservation'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: SafraColors.error),
          onPressed: () => Navigator.pop(context, true),
          child: LocalizedText(confirmed ? 'Request Cancellation' : 'Withdraw'),
        ),
      ],
    ),
  );
  return result ?? false;
}
