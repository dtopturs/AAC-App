import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/settings.dart';

/// Asks for the passcode. Returns true once it is right.
Future<bool> askForPasscode(BuildContext context, Passcode passcode) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => _PasscodeDialog(
      title: 'Enter the passcode',
      action: 'Open',
      check: (digits) => passcode.matches(digits) ? null : 'Not right',
      onDone: (context, _) => Navigator.pop(context, true),
      canForget: true,
    ),
  );
  return result ?? false;
}

/// Lets a helper choose a new passcode. Null if they change their mind.
Future<Passcode?> choosePasscode(BuildContext context) {
  return showDialog<Passcode>(
    context: context,
    builder: (_) => _PasscodeDialog(
      title: 'Choose a passcode',
      action: 'Save',
      check: (_) => null,
      onDone: (context, digits) => Navigator.pop(context, Passcode(digits)),
    ),
  );
}

class _PasscodeDialog extends StatefulWidget {
  final String title;
  final String action;

  /// Returns what is wrong with the digits, or null if nothing is.
  final String? Function(String digits) check;
  final void Function(BuildContext context, String digits) onDone;
  final bool canForget;

  const _PasscodeDialog({
    required this.title,
    required this.action,
    required this.check,
    required this.onDone,
    this.canForget = false,
  });

  @override
  State<_PasscodeDialog> createState() => _PasscodeDialogState();
}

class _PasscodeDialogState extends State<_PasscodeDialog> {
  static const _unlockWords = 'open settings';

  final TextEditingController _text = TextEditingController();
  bool _forgotten = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _text.text.trim();
    if (_forgotten) {
      if (text.toLowerCase() == _unlockWords) {
        widget.onDone(context, text);
      } else {
        setState(() => _error = 'Type: $_unlockWords');
      }
      return;
    }
    final error = text.length == Passcode.length
        ? widget.check(text)
        : 'Enter ${Passcode.length} digits';
    if (error == null) {
      widget.onDone(context, text);
    } else {
      _text.clear();
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(_forgotten ? 'Forgot the passcode?' : widget.title),
      content: SizedBox(
        width: 320,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_forgotten)
              const Text(
                'The passcode only prevents accidents. To get in without it, '
                'type "$_unlockWords". You can then choose a new one.',
              ),
            TextField(
              // A new field, so the right keyboard opens.
              key: ValueKey(_forgotten),
              controller: _text,
              autofocus: true,
              obscureText: !_forgotten,
              keyboardType: _forgotten
                  ? TextInputType.text
                  : TextInputType.number,
              inputFormatters: [
                if (!_forgotten) ...[
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(Passcode.length),
                ],
              ],
              decoration: InputDecoration(
                labelText: _forgotten ? null : '${Passcode.length} digits',
                errorText: _error,
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.canForget && !_forgotten)
          TextButton(
            onPressed: () => setState(() {
              _forgotten = true;
              _error = null;
              _text.clear();
            }),
            child: const Text('Forgot it?'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.action)),
      ],
    );
  }
}
