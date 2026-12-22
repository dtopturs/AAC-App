import '../models/aac_models.dart';
import '../models/board_editing.dart';
import 'hangul.dart';

/// Where a button is, and how to get to it from the home page.
class WordPlace {
  final AACButton button;

  /// The pages on the way, from home to the one with the button.
  final List<String> pageIds;

  /// The folders to press on the way, one for each page but the last.
  final List<AACButton> folders;

  const WordPlace(this.button, this.pageIds, this.folders);

  /// What to press next on [pageId], or null if the way there is through Home.
  /// [coreWordIds] are the buttons that can be pressed on any page.
  String? nextStep(String pageId, {Set<String> coreWordIds = const {}}) {
    if (coreWordIds.contains(button.id)) return button.id;
    final at = pageIds.indexOf(pageId);
    if (at < 0) return null;
    return at == pageIds.length - 1 ? button.id : folders[at].id;
  }
}

/// Knows the shortest way to every button that can be seen.
class WordIndex {
  final List<WordPlace> _places = [];
  final Map<String, WordPlace> _byWord = {};
  final Map<String, WordPlace> _byKoreanWord = {};
  final Map<String, WordPlace> _byId = {};

  WordIndex(Vocabulary vocabulary) {
    final seen = {vocabulary.homePageId};
    final queue = [
      (
        page: vocabulary.homePage,
        pageIds: [vocabulary.homePageId],
        folders: const <AACButton>[],
      ),
    ];
    // Nearest pages first, so the first place found for a word is the closest.
    for (var i = 0; i < queue.length; i++) {
      final (:page, :pageIds, :folders) = queue[i];
      for (var row = 0; row < page.rows; row++) {
        for (var column = 0; column < page.columns; column++) {
          final button = page.buttonAt(row, column);
          if (button == null || button.hidden) continue;
          if (button.action == ButtonAction.openFolder) {
            final target = vocabulary.pages[button.targetPageId];
            if (target == null) continue;
            if (seen.add(target.id)) {
              queue.add((
                page: target,
                pageIds: [...pageIds, target.id],
                folders: [...folders, button],
              ));
            }
          } else if (button.action != ButtonAction.speak) {
            continue;
          }
          final place = WordPlace(button, pageIds, folders);
          _places.add(place);
          _byId[button.id] = place;
          if (button.action == ButtonAction.speak) {
            _byWord.putIfAbsent(button.label.en.toLowerCase(), () => place);
            final korean = button.label.ko;
            if (korean != null) {
              _byKoreanWord.putIfAbsent(korean, () => place);
            }
          }
        }
      }
    }
  }

  List<WordPlace> get places => List.unmodifiable(_places);

  WordPlace? placeOf(String buttonId) => _byId[buttonId];

  /// The nearest place of exactly this word, in English or Korean.
  WordPlace? placeOfWord(String word) =>
      _byWord[word.trim().toLowerCase()] ?? _byKoreanWord[word.trim()];

  /// The button for a word somebody typed, or null if it is on no board. A
  /// Korean word with a particle, such as 물을, gets the picture of the word.
  AACButton? buttonForTyped(String text) {
    final exact = placeOfWord(text)?.button;
    if (exact != null) return exact;
    final word = withoutParticle(text);
    final button = word == null ? null : _byKoreanWord[word]?.button;
    if (button == null ||
        (button.wordType != WordType.noun &&
            button.wordType != WordType.pronoun)) {
      return null;
    }
    return AACButton(
      id: newId('typed'),
      label: LocalizedText(button.label.en, ko: text),
      picture: button.picture,
      wordType: button.wordType,
    );
  }

  /// What the buttons for the English [text] show in another language.
  String textOf(String text, String languageCode) =>
      languageCode == AppLanguage.english.code
      ? text
      : wordsIn(text).map((button) => button.label.of(languageCode)).join(' ');

  static final _punctuation = RegExp(r'[.,!?;:]+$');

  /// Splits a text into buttons, trying longer labels such as "all done" first.
  /// Words that are on no board become buttons without a picture.
  List<AACButton> wordsIn(String text) {
    final words = text.trim().split(RegExp(r'\s+'));
    final found = <AACButton>[];
    for (var start = 0; start < words.length;) {
      if (words[start].isEmpty) break;
      var end = words.length;
      AACButton? button;
      while (button == null && end > start) {
        button = _buttonSaying(words.sublist(start, end).join(' '));
        if (button == null) end--;
      }
      if (button == null) {
        button = AACButton(
          id: newId('word'),
          label: LocalizedText(words[start]),
        );
        end = start + 1;
      }
      found.add(button);
      start = end;
    }
    return found;
  }

  /// The button for exactly [text], which may end in punctuation. Null if there
  /// is none, or if it says something else than its label.
  AACButton? _buttonSaying(String text) {
    final word = text.replaceFirst(_punctuation, '');
    final button = (placeOfWord(text) ?? placeOfWord(word))?.button;
    if (button == null) return null;
    final said = button.spoken.en.toLowerCase();
    if (said != text.toLowerCase() && said != word.toLowerCase()) return null;
    // A typed "i" becomes "I". Otherwise it stays as it was written.
    if (button.spoken.en == text || text == 'i') return button;
    return button.copyWith(label: LocalizedText(text, ko: button.label.ko));
  }

  /// Best matches first: the exact word, then words starting with [text], then
  /// phrases with a word that starts with it.
  List<WordPlace> find(String text, {int limit = 24}) {
    final query = text.trim().toLowerCase();
    if (query.isEmpty) return const [];
    final ranked = List.generate(3, (_) => <WordPlace>[]);
    // Compared key by key, so that 무 already finds 물.
    String keysOf(String korean) => splitHangul(korean.replaceAll(' ', ''));
    final keys = keysOf(query);
    final onlyFirstLetters = isFirstLetters(keys);
    for (final place in _places) {
      final name = place.button.label.en.toLowerCase();
      final korean = place.button.label.ko ?? '';
      if (name == query || korean == query) {
        ranked[0].add(place);
      } else if (name.startsWith(query) ||
          keysOf(korean).startsWith(keys) ||
          (onlyFirstLetters && firstLetters(korean).startsWith(keys))) {
        ranked[1].add(place);
      } else if (name.split(' ').any((part) => part.startsWith(query)) ||
          korean.split(' ').any((part) => keysOf(part).startsWith(keys))) {
        ranked[2].add(place);
      }
    }
    // The boards say 먹어요, but a dictionary says 먹다.
    if (query.length > 1 &&
        query.endsWith('다') &&
        ranked.every((places) => places.isEmpty)) {
      return find(query.substring(0, query.length - 1), limit: limit);
    }
    return ranked.expand((places) => places).take(limit).toList();
  }
}
