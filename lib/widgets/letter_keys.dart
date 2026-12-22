import 'package:flutter/material.dart';

import '../models/aac_models.dart';
import 'app_colors.dart';
import 'frame_look.dart';
import 'localized.dart';

/// A large on-screen keyboard that leaves the message in view. When the app is
/// in Korean it has Korean letters, and a key to change to English ones.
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
  static const _korean = ['ㅂㅈㄷㄱㅅㅛㅕㅑㅐㅔ', 'ㅁㄴㅇㄹㅎㅗㅓㅏㅣ,', 'ㅋㅌㅊㅍㅠㅜㅡ.?'];
  static const _shifted = {
    'ㅂ': 'ㅃ', 'ㅈ': 'ㅉ', 'ㄷ': 'ㄸ', 'ㄱ': 'ㄲ', 'ㅅ': 'ㅆ', //
    'ㅐ': 'ㅒ', 'ㅔ': 'ㅖ',
  };
  static const _numbers = ['1234567890', r'-/:;()$&@"', '.,?!\'+=%#*'];

  bool _showNumbers = false;
  bool _showEnglish = false;

  /// Shows the double letters, for one letter.
  bool _isShifted = false;

  void _typeKorean(String letter) {
    widget.onLetter(letter);
    if (_isShifted) setState(() => _isShifted = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isKorean =
        Localizations.localeOf(context).languageCode == AppLanguage.korean.code;
    final showKorean = isKorean && !_showEnglish && !_showNumbers;
    return Column(
      spacing: 5,
      children: [
        if (showKorean)
          for (final (i, row) in _korean.indexed)
            Expanded(
              child: _row([
                if (i == 2)
                  _Key(
                    icon: _isShifted
                        ? Icons.keyboard_capslock_rounded
                        : Icons.keyboard_arrow_up_rounded,
                    name: l10n.doubleLetters,
                    dark: true,
                    onTap: () => setState(() => _isShifted = !_isShifted),
                  ),
                for (final letter in row.split(''))
                  if (_isShifted && _shifted.containsKey(letter))
                    _Key(
                      label: _shifted[letter],
                      onTap: () => _typeKorean(_shifted[letter]!),
                    )
                  else
                    _Key(label: letter, onTap: () => _typeKorean(letter)),
              ]),
            )
        else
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
              label: !_showNumbers
                  ? '123'
                  : isKorean && !_showEnglish
                  ? 'ㄱㄴㄷ'
                  : 'abc',
              name: _showNumbers ? l10n.letters : l10n.numbers,
              dark: true,
              onTap: () => setState(() {
                _showNumbers = !_showNumbers;
                _isShifted = false;
              }),
            ),
            if (isKorean)
              _Key(
                label: '한/영',
                name: l10n.changeKeyboardLanguage,
                dark: true,
                onTap: () => setState(() {
                  _showEnglish = _showNumbers ? _showEnglish : !_showEnglish;
                  _showNumbers = _isShifted = false;
                }),
              ),
            Expanded(
              flex: 3,
              child: _Key(label: l10n.space, onTap: widget.onSpace),
            ),
            _Key(
              icon: Icons.backspace_rounded,
              name: l10n.deleteLetter,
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
