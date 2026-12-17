import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/l10n.dart';

Future<bool> confirmAgencyEditorExit(
  BuildContext context, {
  required Future<bool> Function() save,
}) async {
  final l10n = context.l10n;
  final choice = await showDialog<_ExitChoice>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(l10n.expeditionUnsavedChanges),
      content: Text(l10n.expeditionUnsavedChangesBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: Text(l10n.expeditionContinueEditing),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialog, _ExitChoice.discard),
          child: Text(l10n.expeditionDiscardChanges),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, _ExitChoice.save),
          child: Text(l10n.uiSaveChanges),
        ),
      ],
    ),
  );
  return switch (choice) {
    _ExitChoice.save when context.mounted => await save(),
    _ExitChoice.discard => true,
    _ => false,
  };
}

enum _ExitChoice { save, discard }

void leaveAgencyTripChild(BuildContext context, String fallback) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}
