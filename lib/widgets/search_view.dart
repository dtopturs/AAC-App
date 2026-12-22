import 'package:flutter/material.dart';

import '../services/word_index.dart';
import 'aac_grid_button.dart';
import 'app_colors.dart';
import 'frame_look.dart';
import 'letter_keys.dart';
import 'localized.dart';

/// Finds a word on the boards, then hands over to showing the way to it.
class SearchView extends StatefulWidget {
  final WordIndex index;
  final ValueChanged<WordPlace> onChosen;

  const SearchView({super.key, required this.index, required this.onChosen});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  String _text = '';

  void _type(String letter) => setState(() => _text += letter);

  void _delete() {
    if (_text.isEmpty) return;
    setState(() => _text = _text.substring(0, _text.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final results = widget.index.find(_text);
    return Column(
      spacing: 8,
      children: [
        Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.paper,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            spacing: 10,
            children: [
              const Icon(Icons.search_rounded, color: AppColors.quietText),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _text.isEmpty ? context.l10n.searchHint : _text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      color: _text.isEmpty
                          ? AppColors.quietText
                          : AppColors.text,
                    ),
                  ),
                ),
              ),
              if (_text.isNotEmpty)
                IconButton(
                  tooltip: context.l10n.searchClear,
                  onPressed: () => setState(() => _text = ''),
                  icon: const Icon(Icons.close_rounded),
                ),
            ],
          ),
        ),
        Expanded(
          flex: 2,
          child: results.isEmpty
              ? Center(
                  child: Text(
                    _text.isEmpty ? '' : context.l10n.searchNone,
                    style: TextStyle(
                      fontSize: 18,
                      color: FrameLook.of(context).onFrame,
                    ),
                  ),
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: results.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 5),
                  itemBuilder: (_, i) => _Result(
                    place: results[i],
                    onTap: () => widget.onChosen(results[i]),
                  ),
                ),
        ),
        Expanded(
          flex: 5,
          child: LetterKeys(
            onLetter: _type,
            onSpace: () => _type(' '),
            onDelete: _delete,
          ),
        ),
      ],
    );
  }
}

class _Result extends StatelessWidget {
  final WordPlace place;
  final VoidCallback onTap;

  const _Result({required this.place, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final way = [
      context.l10n.home,
      for (final folder in place.folders) folder.label.on(context),
    ].join(' › ');
    return SizedBox(
      width: 130,
      child: Column(
        spacing: 2,
        children: [
          Expanded(
            child: AACGridButton(button: place.button, onTap: (_) => onTap()),
          ),
          Text(
            way,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: FrameLook.of(context).onFrame,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
