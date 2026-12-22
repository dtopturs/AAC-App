import 'package:flutter/material.dart';

import '../models/aac_models.dart';
import '../models/board_editing.dart';
import '../models/phrase.dart';
import '../services/sentence.dart';
import 'app_colors.dart';
import 'localized.dart';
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
  late final String _before =
      widget.phrase?.textIn(Localizations.localeOf(context).languageCode) ?? '';
  late final _text = TextEditingController(text: _before);
  late final _group = TextEditingController(
    text: context.l10n.groupName(widget.group),
  );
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
    if (phrase != null && text == _before) return phrase.buttons;
    if (languageOf(text, AppLanguage.english) == AppLanguage.english) {
      return widget.wordsIn(text);
    }
    // A Korean sentence stays whole, because its words have endings that the
    // ones on the boards don't.
    return [
      AACButton(
        id: newId('phrase'),
        label: LocalizedText(text),
        picture: phrase?.buttonsIn(AppLanguage.korean.code).first.picture,
        wordType: WordType.social,
      ),
    ];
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
          group: group.isEmpty
              ? Phrase.mainGroup
              : context.l10n.savedGroup(group),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final buttons = _buttons;
    final pictures = buttons.map((button) => button.picture).nonNulls.take(8);
    final groups = {...widget.groups, Phrase.mainGroup};
    return AlertDialog(
      scrollable: true,
      title: Text(widget.phrase == null ? l10n.newPhrase : l10n.changePhrase),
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
                labelText: l10n.whatItSays,
                border: const OutlineInputBorder(),
                errorText: _triedToSave && buttons.isEmpty ? l10n.needed : null,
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
              label: Text(l10n.listen),
            ),
            TextField(
              controller: _group,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.group,
                helperText: l10n.groupHelp,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final name in groups.map(l10n.groupName))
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
            child: Text(l10n.delete),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}
