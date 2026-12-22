import 'package:flutter/material.dart';

import '../models/aac_models.dart';
import '../state/message_controller.dart';
import 'aac_grid_button.dart';
import 'letter_keys.dart';

/// Typing, with likely words above the keys.
class KeyboardView extends StatelessWidget {
  final MessageController message;

  /// Likely next words for the message as it is now.
  final List<AACButton> Function() predict;
  final ValueChanged<String> onLetter;
  final VoidCallback onSpace;
  final void Function(AACButton button, Rect position) onWord;

  const KeyboardView({
    super.key,
    required this.message,
    required this.predict,
    required this.onLetter,
    required this.onSpace,
    required this.onWord,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 8,
      children: [
        Expanded(
          child: ListenableBuilder(
            listenable: message,
            builder: (_, _) {
              final words = predict();
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 5,
                children: [
                  for (var i = 0; i < 6; i++)
                    Expanded(
                      child: i < words.length
                          ? AACGridButton(
                              key: ValueKey((
                                words[i].label.en,
                                words[i].label.ko,
                              )),
                              button: words[i],
                              onTap: (position) => onWord(words[i], position),
                            )
                          : const SizedBox.shrink(),
                    ),
                ],
              );
            },
          ),
        ),
        Expanded(
          flex: 4,
          child: LetterKeys(
            onLetter: onLetter,
            onSpace: onSpace,
            onDelete: message.deleteLetter,
          ),
        ),
      ],
    );
  }
}
