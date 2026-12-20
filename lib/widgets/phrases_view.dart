import 'package:flutter/material.dart';

import '../models/phrase.dart';
import '../state/message_controller.dart';
import '../state/phrases_controller.dart';
import 'app_colors.dart';
import 'frame_look.dart';
import 'picture_view.dart';

/// Saved messages that are spoken with one tap.
class PhrasesView extends StatefulWidget {
  final PhrasesController phrases;
  final MessageController message;
  final ValueChanged<Phrase> onSpeak;
  final VoidCallback onSave;
  final ValueChanged<Phrase> onDelete;

  const PhrasesView({
    super.key,
    required this.phrases,
    required this.message,
    required this.onSpeak,
    required this.onSave,
    required this.onDelete,
  });

  @override
  State<PhrasesView> createState() => _PhrasesViewState();
}

class _PhrasesViewState extends State<PhrasesView> {
  bool _deleting = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.phrases, widget.message]),
      builder: (context, _) {
        final phrases = widget.phrases.phrases;
        final look = FrameLook.of(context);
        final message = widget.message.buttons;
        // Start afresh once the last one is gone, so a phrase saved next is
        // never deleted by a tap meant to speak it.
        if (phrases.isEmpty) _deleting = false;
        final deleting = _deleting;
        final canSave = message.isNotEmpty && !widget.phrases.contains(message);
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: look.control,
                      disabledBackgroundColor: look.control.withValues(
                        alpha: 0.5,
                      ),
                      disabledForegroundColor: Colors.white70,
                    ),
                    onPressed: canSave ? widget.onSave : null,
                    icon: const Icon(Icons.favorite_rounded),
                    label: const Text('Save this message'),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: look.onFrame,
                      disabledForegroundColor: look.onFrame.withValues(
                        alpha: 0.4,
                      ),
                    ),
                    onPressed: phrases.isEmpty
                        ? null
                        : () => setState(() => _deleting = !deleting),
                    child: Text(deleting ? 'Done' : 'Delete phrases'),
                  ),
                ],
              ),
              Expanded(
                child: phrases.isEmpty
                    ? Center(
                        child: Text(
                          'No saved phrases yet. Make a message, then choose '
                          '"Save this message".',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18, color: look.onFrame),
                        ),
                      )
                    : GridView.builder(
                        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 300,
                          mainAxisExtent:
                              64 + MediaQuery.textScalerOf(context).scale(44),
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                        itemCount: phrases.length,
                        itemBuilder: (context, index) => _PhraseTile(
                          phrase: phrases[index],
                          deleting: deleting,
                          onTap: () => deleting
                              ? widget.onDelete(phrases[index])
                              : widget.onSpeak(phrases[index]),
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PhraseTile extends StatelessWidget {
  static const _maxPictures = 5;

  final Phrase phrase;
  final bool deleting;
  final VoidCallback onTap;

  const _PhraseTile({
    required this.phrase,
    required this.deleting,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = phrase.textIn('en');
    final pictures = phrase.buttons
        .map((button) => button.picture)
        .nonNulls
        .take(_maxPictures);
    return Semantics(
      button: true,
      label: deleting ? 'Delete $text' : text,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: AppColors.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(
            color: deleting ? AppColors.alert : AppColors.paper,
            width: 3,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Column(
                    spacing: 4,
                    children: [
                      if (pictures.isNotEmpty)
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            spacing: 4,
                            children: [
                              for (final picture in pictures)
                                Flexible(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 48,
                                    ),
                                    child: PictureView(picture),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      Text(
                        text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
                if (deleting)
                  const Icon(Icons.delete_rounded, color: AppColors.alert),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
