import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/l10n.dart';
import '../reminders/reminder_service.dart';

const tripShareHost = 'safra-travel-dz.vercel.app';

Uri tripShareUrl(String tripId) => Uri.https(tripShareHost, '/trips/$tripId');

Future<void> shareTrip(
  BuildContext context,
  String tripId,
  String title,
) async {
  final link = tripShareUrl(tripId).toString();
  final box = context.findRenderObject();
  final origin = box is RenderBox
      ? box.localToGlobal(Offset.zero) & box.size
      : null;
  try {
    final result = await SharePlus.instance.share(
      ShareParams(text: link, title: title, sharePositionOrigin: origin),
    );
    if (context.mounted && result.status == ShareResultStatus.success) {
      final container = ProviderScope.containerOf(context, listen: false);
      try {
        await container.read(reminderServiceProvider).used('sharing');
      } catch (_) {
        /* Sharing has already succeeded. */
      }
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.tripShareFailed)));
    }
  }
}
