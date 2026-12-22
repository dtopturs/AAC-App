import 'package:flutter/material.dart';

import '../models/aac_models.dart';
import '../models/phrase.dart';
import 'app_colors.dart';
import 'picture_view.dart';

/// What the helper decided to do with a phrase.
sealed class PhraseEdit {
  const PhraseEdit();
}

class SavePhraseEdit extends PhraseEdit {
  final Phrase phrase;

  const SavePhraseEdit(this.phrase);
}

class DeletePhraseEdit extends PhraseEdit {
  const DeletePhraseEdit();
}

/// Changes one phrase, or writes a new one. Returns a [PhraseEdit].
class PhraseDialog extends StatefulWidget {
  /// Null for a new phrase.
  final Phrase? phrase;
  final String group;
  final List<String> groups;

  /// Finds the buttons, and so the pictures, for a text.
  final List<AACButton> Function(String text) wordsIn;
  final ValueChanged<List<AACButton>> onListen;

  const PhraseDialog({
    super.key,
    required this.phrase,
    required this.group,
    required this.groups,
    required this.wordsIn,
    required this.onListen,
  });

  @override
  State<PhraseDialog> createState() => _PhraseDialogState();
}

class _PhraseDialogState extends State<PhraseDialog> {
  late final String _before = widget.phrase?.textIn('en') ?? '';
  late final _text = TextEditingController(text: _before);
  late final _group = TextEditingController(text: widget.group);
  bool _triedToSave = false;

  @override
  void dispose() {
    _text.dispose();
    _group.dispose();
    super.dispose();
  }

  /// Unchanged text keeps its own buttons, with their recordings and photos.
  List<AACButton> get _buttons {
    final text = _text.text.trim();
    final phrase = widget.phrase;
    return phrase != null && text == _before
        ? phrase.buttons
        : widget.wordsIn(text);
  }

  void _save() {
    final buttons = _buttons;
    if (buttons.isEmpty) return setState(() => _triedToSave = true);
    final group = _group.text.trim();
    Navigator.pop<PhraseEdit>(
      context,
      SavePhraseEdit(
        Phrase(
          List.unmodifiable(buttons),
          group: group.isEmpty ? Phrase.mainGroup : group,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final buttons = _buttons;
    final pictures = buttons.map((button) => button.picture).nonNulls.take(8);
    final groups = {...widget.groups, Phrase.mainGroup};
    return AlertDialog(
      scrollable: true,
      title: Text(widget.phrase == null ? 'New phrase' : 'Change phrase'),
      content: SizedBox(
        width: 460,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            TextField(
              controller: _text,
              autofocus: widget.phrase == null,
              textCapitalization: TextCapitalization.sentences,
              minLines: 1,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'What it says',
                border: const OutlineInputBorder(),
                errorText: _triedToSave && buttons.isEmpty
                    ? 'This is needed'
                    : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
            SizedBox(
              height: 44,
              child: Row(
                spacing: 6,
                children: [
                  for (final picture in pictures)
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 44),
                        child: PictureView(picture),
                      ),
                    ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: buttons.isEmpty
                  ? null
                  : () => widget.onListen(buttons),
              icon: const Icon(Icons.volume_up_rounded),
              label: const Text('Listen'),
            ),
            TextField(
              controller: _group,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Group',
                helperText: 'Choose one below, or type a new name.',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final name in groups)
                  ChoiceChip(
                    label: Text(name),
                    selected: _group.text.trim() == name,
                    onSelected: (_) => setState(() => _group.text = name),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        if (widget.phrase != null)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.alert),
            onPressed: () =>
                Navigator.pop<PhraseEdit>(context, const DeletePhraseEdit()),
            child: const Text('Delete'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
