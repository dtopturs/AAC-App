import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'frame_look.dart';
import 'localized.dart';

/// A large on-screen keyboard that leaves the message in view.
class LetterKeys extends StatefulWidget {
  final ValueChanged<String> onLetter;
  final VoidCallback onSpace;
  final VoidCallback onDelete;

  const LetterKeys({
    super.key,
    required this.onLetter,
    required this.onSpace,
    required this.onDelete,
  });

  @override
  State<LetterKeys> createState() => _LetterKeysState();
}

class _LetterKeysState extends State<LetterKeys> {
  static const _letters = ['qwertyuiop', "asdfghjkl'", 'zxcvbnm,.?'];
  static const _numbers = ['1234567890', r'-/:;()$&@"', '.,?!\'+=%#*'];

  bool _showNumbers = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 5,
      children: [
        for (final row in _showNumbers ? _numbers : _letters)
          Expanded(
            child: _row([
              for (final letter in row.split(''))
                _Key(label: letter, onTap: () => widget.onLetter(letter)),
            ]),
          ),
        Expanded(
          child: _row([
            _Key(
              label: _showNumbers ? 'abc' : '123',
              name: _showNumbers ? context.l10n.letters : context.l10n.numbers,
              dark: true,
              onTap: () => setState(() => _showNumbers = !_showNumbers),
            ),
            Expanded(
              flex: 3,
              child: _Key(label: context.l10n.space, onTap: widget.onSpace),
            ),
            _Key(
              icon: Icons.backspace_rounded,
              name: context.l10n.deleteLetter,
              dark: true,
              onTap: widget.onDelete,
            ),
          ]),
        ),
      ],
    );
  }

  Widget _row(List<Widget> keys) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 5,
    children: [
      for (final key in keys) key is Expanded ? key : Expanded(child: key),
    ],
  );
}

class _Key extends StatelessWidget {
  final String? label;
  final IconData? icon;

  /// What a screen reader says, if not the label.
  final String? name;
  final bool dark;
  final VoidCallback onTap;

  const _Key({
    this.label,
    this.icon,
    this.name,
    this.dark = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = dark ? Colors.white : AppColors.text;
    return Semantics(
      button: true,
      label: name ?? label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: dark ? FrameLook.of(context).control : AppColors.paper,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: icon != null
                    ? Icon(icon, color: color, size: 30)
                    : Text(
                        label!,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w500,
                          color: color,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
