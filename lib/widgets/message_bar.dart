import 'package:flutter/material.dart';

import '../models/aac_models.dart';
import '../state/message_controller.dart';
import 'aac_grid_button.dart';
import 'app_colors.dart';
import 'control_button.dart';
import 'highlight.dart';
import 'localized.dart';

/// Shows the message being built, with buttons to fix it and say it. Tapping
/// the message says it too.
class MessageBar extends StatelessWidget {
  static const height = 92.0;
  static const wordWidth = 84.0;
  static const buttonWidth = 84.0;

  final MessageController message;
  final VoidCallback onDeleteLast;
  final VoidCallback onClear;
  final VoidCallback onSpeak;

  /// Draws attention to Speak, as the next thing to press.
  final bool highlightSpeak;

  const MessageBar({
    super.key,
    required this.message,
    required this.onDeleteLast,
    required this.onClear,
    required this.onSpeak,
    this.highlightSpeak = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ListenableBuilder(
        listenable: message,
        builder: (context, _) => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 5,
          children: [
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: message.isEmpty
                      ? _placeholder(context)
                      : GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onSpeak,
                          child: _words(),
                        ),
                ),
              ),
            ),
            SizedBox(
              width: buttonWidth,
              child: ControlButton(
                Icons.backspace_rounded,
                context.l10n.undoWord,
                looksEnabled: !message.isEmpty,
                onTap: onDeleteLast,
              ),
            ),
            SizedBox(
              width: buttonWidth,
              child: ControlButton(
                Icons.delete_rounded,
                context.l10n.clear,
                looksEnabled: !message.isEmpty,
                onTap: onClear,
              ),
            ),
            SizedBox(
              width: buttonWidth,
              child: Highlight(
                on: highlightSpeak,
                child: ControlButton(
                  Icons.volume_up_rounded,
                  context.l10n.speak,
                  color: AppColors.speak,
                  looksEnabled: !message.isEmpty,
                  onTap: onSpeak,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Text(
          context.l10n.messageEmpty,
          style: const TextStyle(color: AppColors.quietText, fontSize: 18),
        ),
      ),
    );
  }

  Widget _words() => _MessageWords(message.buttons);
}

/// The picked words, scrolled so the newest one is always visible.
class _MessageWords extends StatefulWidget {
  final List<AACButton> buttons;

  const _MessageWords(this.buttons);

  @override
  State<_MessageWords> createState() => _MessageWordsState();
}

class _MessageWordsState extends State<_MessageWords> {
  final ScrollController _scroll = ScrollController();

  @override
  void didUpdateWidget(_MessageWords old) {
    super.didUpdateWidget(old);
    if (widget.buttons.length <= old.buttons.length) return;
    // In case the person had scrolled back to check the start.
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        // Reversed so position 0 is the end, where new words appear.
        reverse: true,
        child: Row(
          children: [
            for (final button in widget.buttons)
              Container(
                width: MessageBar.wordWidth,
                padding: const EdgeInsets.only(right: 4),
                child: AACTile(button, plain: true),
              ),
          ],
        ),
      ),
    );
  }
}
