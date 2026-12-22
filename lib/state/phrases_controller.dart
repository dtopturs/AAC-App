import 'package:flutter/foundation.dart';

import '../models/aac_models.dart';
import '../models/phrase.dart';
import '../services/json_store.dart';

/// Holds the saved phrases, in the order they are shown.
class PhrasesController extends ChangeNotifier {
  final JsonStore _store;
  List<Phrase> _phrases = const [];

  PhrasesController([JsonStore? store])
    : _store = store ?? JsonStore('aac_phrases');

  List<Phrase> get phrases => _phrases;

  /// The names of the groups, in the order their first phrases were added.
  List<String> get groups =>
      {for (final phrase in _phrases) phrase.group}.toList();

  List<Phrase> inGroup(String? group) => [
    for (final phrase in _phrases)
      if (group == null || phrase.group == group) phrase,
  ];

  /// Reads the saved phrases. [starters] are used the first time, and added
  /// once to phrases saved before there were any. [update] brings their saved
  /// buttons up to date.
  Future<void> load({
    List<Phrase> starters = const [],
    AACButton Function(AACButton button)? update,
  }) async {
    _phrases =
        await _store.load((json) {
          final isOld = json is List<dynamic>;
          final list = isOld
              ? json
              : (json as Map<String, dynamic>)['phrases'] as List<dynamic>;
          final saved = [
            for (final phrase in list)
              Phrase.fromJson(phrase as Map<String, dynamic>)
                  .mapButtons(update),
          ];
          final known = {for (final phrase in saved) _key(phrase.buttons)};
          return [
            ...saved,
            if (isOld)
              for (final phrase in starters)
                if (!known.contains(_key(phrase.buttons))) phrase,
          ];
        }) ??
        starters;
  }

  static String _key(List<AACButton> buttons) =>
      Phrase(buttons).textIn('en').toLowerCase();

  bool contains(List<AACButton> buttons) =>
      _phrases.any((phrase) => _key(phrase.buttons) == _key(buttons));

  Future<void> add(
    List<AACButton> buttons, {
    String group = Phrase.mainGroup,
  }) =>
      _update([..._phrases, Phrase(List.unmodifiable(buttons), group: group)]);

  Future<void> change(Phrase old, Phrase changed) => _update([
    for (final phrase in _phrases) identical(phrase, old) ? changed : phrase,
  ]);

  Future<void> remove(Phrase phrase) => _update([
    for (final other in _phrases)
      if (!identical(other, phrase)) other,
  ]);

  /// Moves a phrase [by] places among those of [group], or among all if null.
  Future<void> move(Phrase phrase, int by, {String? group}) async {
    final shown = inGroup(group);
    final from = shown.indexWhere((other) => identical(other, phrase));
    final to = from + by;
    if (from < 0 || to < 0 || to >= shown.length) return;
    final target = shown[to];
    final others = [
      for (final other in _phrases)
        if (!identical(other, phrase)) other,
    ];
    final at = others.indexWhere((other) => identical(other, target));
    await _update(others..insert(by > 0 ? at + 1 : at, phrase));
  }

  Future<void> replaceAll(List<Phrase> phrases) =>
      _update(List.unmodifiable(phrases));

  Future<void> _update(List<Phrase> phrases) {
    _phrases = phrases;
    notifyListeners();
    return _store.save({
      'phrases': [for (final phrase in phrases) phrase.toJson()],
    });
  }
}
