import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/settings.dart';
import 'localized.dart';

/// Asks for the passcode. Returns true once it is right.
Future<bool> askForPasscode(BuildContext context, Passcode passcode) async {
  final l10n = context.l10n;
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => _PasscodeDialog(
      title: l10n.passcodeEnter,
      action: l10n.open,
      check: (digits) => passcode.matches(digits) ? null : l10n.passcodeWrong,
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
      title: context.l10n.passcodeChoose,
      action: context.l10n.save,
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
    final l10n = context.l10n;
    if (_forgotten) {
      final words = l10n.passcodeUnlockWords;
      // The English words always work, so nobody is locked out.
      if ([words.toLowerCase(), 'open settings'].contains(text.toLowerCase())) {
        widget.onDone(context, text);
      } else {
        setState(() => _error = l10n.passcodeType(words));
      }
      return;
    }
    final error = text.length == Passcode.length
        ? widget.check(text)
        : l10n.passcodeEnterDigits(Passcode.length);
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
      title: Text(_forgotten ? context.l10n.passcodeForgotTitle : widget.title),
      content: SizedBox(
        width: 320,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_forgotten)
              Text(
                context.l10n.passcodeForgotText(
                  context.l10n.passcodeUnlockWords,
                ),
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
                labelText: _forgotten
                    ? null
                    : context.l10n.passcodeDigits(Passcode.length),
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
            child: Text(context.l10n.passcodeForgot),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.action)),
      ],
    );
  }
}
