import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/l10n.dart';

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
    await SharePlus.instance.share(
      ShareParams(text: link, title: title, sharePositionOrigin: origin),
    );
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.tripShareFailed)));
    }
  }
}
