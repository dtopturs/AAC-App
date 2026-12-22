import 'package:flutter/material.dart';

import '../models/phrase.dart';
import '../state/message_controller.dart';
import '../state/phrases_controller.dart';
import 'app_colors.dart';
import 'frame_look.dart';
import 'localized.dart';
import 'picture_view.dart';

/// Saved messages that are spoken with one tap, sorted into groups.
class PhrasesView extends StatefulWidget {
  final PhrasesController phrases;
  final MessageController message;
  final ValueChanged<Phrase> onSpeak;

  /// Saves the message to the group with this name.
  final ValueChanged<String> onSave;

  /// Opens a phrase to change it, or with null, a new one for a group.
  final void Function(Phrase? phrase, String group) onEdit;
  final void Function(Phrase phrase, int by, String? group) onMove;

  const PhrasesView({
    super.key,
    required this.phrases,
    required this.message,
    required this.onSpeak,
    required this.onSave,
    required this.onEdit,
    required this.onMove,
  });

  @override
  State<PhrasesView> createState() => _PhrasesViewState();
}

class _PhrasesViewState extends State<PhrasesView> {
  bool _editing = false;

  /// Null shows every group.
  String? _group;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.phrases, widget.message]),
      builder: (context, _) {
        final groups = widget.phrases.groups;
        // The last phrase of a group takes its tab with it.
        final group = groups.contains(_group) ? _group : null;
        final phrases = widget.phrases.inGroup(group);
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              _actions(group),
              if (groups.length > 1) _tabs(groups, group),
              Expanded(
                child: phrases.isEmpty ? _empty() : _grid(phrases, group),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _actions(String? group) {
    final look = FrameLook.of(context);
    final message = widget.message.buttons;
    final canSave = message.isNotEmpty && !widget.phrases.contains(message);
    final saveTo = group ?? Phrase.mainGroup;
    final style = FilledButton.styleFrom(
      backgroundColor: look.control,
      disabledBackgroundColor: look.control.withValues(alpha: 0.5),
      disabledForegroundColor: Colors.white70,
    );
    return OverflowBar(
      alignment: MainAxisAlignment.spaceBetween,
      children: [
        if (_editing)
          FilledButton.icon(
            style: style,
            onPressed: () => widget.onEdit(null, saveTo),
            icon: const Icon(Icons.add_rounded),
            label: Text(context.l10n.newPhrase),
          )
        else
          FilledButton.icon(
            style: style,
            onPressed: canSave ? () => widget.onSave(saveTo) : null,
            icon: const Icon(Icons.favorite_rounded),
            label: Text(context.l10n.saveThisMessage),
          ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: look.onFrame),
          onPressed: () => setState(() => _editing = !_editing),
          child: Text(_editing ? context.l10n.done : context.l10n.editPhrases),
        ),
      ],
    );
  }

  Widget _tabs(List<String> groups, String? group) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 6,
        children: [
          for (final name in [null, ...groups])
            _Tab(
              label: name == null
                  ? context.l10n.allPhrases
                  : context.l10n.groupName(name),
              selected: name == group,
              onTap: () => setState(() => _group = name),
            ),
        ],
      ),
    );
  }

  Widget _empty() {
    return Center(
      child: Text(
        context.l10n.noPhrases,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 18, color: FrameLook.of(context).onFrame),
      ),
    );
  }

  Widget _grid(List<Phrase> phrases, String? group) {
    final textHeight = MediaQuery.textScalerOf(context).scale(44);
    return GridView.builder(
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 300,
        mainAxisExtent: 64 + textHeight + (_editing ? 48 : 0),
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: phrases.length,
      itemBuilder: (context, index) {
        final phrase = phrases[index];
        if (!_editing) {
          return _PhraseTile(
            phrase: phrase,
            onTap: () => widget.onSpeak(phrase),
          );
        }
        return _PhraseTile(
          phrase: phrase,
          onTap: () => widget.onEdit(phrase, phrase.group),
          onEarlier: index == 0 ? null : () => widget.onMove(phrase, -1, group),
          onLater: index == phrases.length - 1
              ? null
              : () => widget.onMove(phrase, 1, group),
          editing: true,
        );
      },
    );
  }
}

class _Tab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Tab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final control = FrameLook.of(context).control;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? Colors.white : control,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: selected ? control : Colors.white,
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

class _PhraseTile extends StatelessWidget {
  static const _maxPictures = 5;

  final Phrase phrase;
  final bool editing;
  final VoidCallback onTap;
  final VoidCallback? onEarlier;
  final VoidCallback? onLater;

  const _PhraseTile({
    required this.phrase,
    this.editing = false,
    required this.onTap,
    this.onEarlier,
    this.onLater,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      borderRadius: BorderRadius.circular(6),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(child: _content(context)),
          if (editing)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: context.l10n.moveEarlier,
                  onPressed: onEarlier,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const Icon(Icons.edit_rounded, color: AppColors.control),
                IconButton(
                  tooltip: context.l10n.moveLater,
                  onPressed: onLater,
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    final text = phrase.textIn(Localizations.localeOf(context).languageCode);
    final pictures = phrase.buttons
        .map((button) => button.picture)
        .nonNulls
        .take(_maxPictures);
    return Semantics(
      button: true,
      label: editing ? context.l10n.changeText(text) : text,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                            constraints: const BoxConstraints(maxWidth: 48),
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
      ),
    );
  }
}
