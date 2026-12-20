import 'package:flutter/material.dart';

/// Shows who made the pictures, which their license requires.
Future<void> showAboutApp(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: const Text('About this app'),
      content: const SizedBox(
        width: 440,
        child: SelectableText(
          'Pictures\n\n'
          'The pictographic symbols used are the property of the Government '
          'of Aragón and have been created by Sergio Palao for ARASAAC '
          '(https://arasaac.org), that distributes them under Creative '
          'Commons License BY-NC-SA '
          '(https://creativecommons.org/licenses/by-nc-sa/4.0/).\n\n'
          'This means the pictures may not be used commercially.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => showLicensePage(context: context),
          child: const Text('Software licenses'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
