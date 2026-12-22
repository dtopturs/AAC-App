import 'package:flutter/material.dart';

import 'localized.dart';

/// Shows who made the pictures, which their license requires.
Future<void> showAboutApp(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(context.l10n.aboutApp),
      content: SizedBox(
        width: 440,
        child: SelectableText(context.l10n.aboutText),
      ),
      actions: [
        TextButton(
          onPressed: () => showLicensePage(context: context),
          child: Text(context.l10n.softwareLicenses),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.close),
        ),
      ],
    ),
  );
}
