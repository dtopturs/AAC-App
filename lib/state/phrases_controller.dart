import 'package:flutter/foundation.dart';

import '../models/aac_models.dart';
import '../models/phrase.dart';
import '../services/json_store.dart';

/// Holds the saved phrases, oldest first so they never change places.
class PhrasesController extends ChangeNotifier {
  final JsonStore _store;
  List<Phrase> _phrases = const [];

  PhrasesController([JsonStore? store])
    : _store = store ?? JsonStore('aac_phrases');

  List<Phrase> get phrases => _phrases;

  Future<void> load() async {
    _phrases =
        await _store.load(
          (json) => [
            for (final phrase in json as List<dynamic>)
              Phrase.fromJson(phrase as Map<String, dynamic>),
          ],
        ) ??
        _phrases;
  }

  bool contains(List<AACButton> buttons) {
    final text = Phrase(buttons).textIn('en');
    return _phrases.any((phrase) => phrase.textIn('en') == text);
  }

  Future<void> add(List<AACButton> buttons) =>
      _update([..._phrases, Phrase(List.unmodifiable(buttons))]);

  Future<void> remove(Phrase phrase) => _update([
    for (final other in _phrases)
      if (!identical(other, phrase)) other,
  ]);

  Future<void> replaceAll(List<Phrase> phrases) =>
      _update(List.unmodifiable(phrases));

  Future<void> _update(List<Phrase> phrases) {
    _phrases = phrases;
    notifyListeners();
    return _store.save([for (final phrase in phrases) phrase.toJson()]);
  }
}
