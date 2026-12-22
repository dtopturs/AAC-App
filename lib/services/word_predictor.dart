import 'json_store.dart';

/// Guesses the next word from common English and from what this person has said
/// before. Everything it learns stays on the device.
class WordPredictor {
  static const _maxWords = 500;
  static const _maxNext = 24;

  /// Common next words. '' is the start of a message.
  static const _common = {
    '': 'I can what where please help yes no you my the it',
    'i': 'want need like feel am have don\'t can love think will know',
    'you': 'are can want like have know need going',
    'we': 'are can go need want have will',
    'he': 'is has wants can likes went',
    'she': 'is has wants can likes went',
    'they': 'are have want can like went',
    'it': 'is hurts was looks feels',
    'want': 'to more a the some help it that',
    'need': 'help to a more the some it',
    'like': 'it to that the you this',
    'love': 'you it my to this',
    'feel': 'happy sad tired sick good bad angry better',
    'am': 'hungry tired happy sad ready sick fine not',
    'don\'t': 'want like know need feel understand touch',
    'can': 'I you we have help go',
    'have': 'a to my some the more',
    'to': 'go eat drink play watch see the talk sleep',
    'go': 'to home outside out now there',
    'going': 'to home out there',
    'eat': 'lunch dinner breakfast pizza more now',
    'drink': 'water coffee juice milk tea',
    'play': 'games music with outside',
    'watch': 'TV a movie it the',
    'more': 'please food water time help',
    'the': 'bathroom store TV park doctor movie',
    'my': 'mom dad friend phone head stomach name family',
    'a': 'break drink movie snack nap friend',
    'some': 'water food help more coffee',
    'what': 'is time are do happened',
    'where': 'is are my the did',
    'when': 'is are can do will',
    'who': 'is are can will',
    'how': 'are much many do long',
    'why': 'not are is do did',
    'is': 'it the that he she my not',
    'are': 'you we they not my',
    'please': 'help stop wait come give',
    'help': 'me please with my',
    'stop': 'it please that now',
    'not': 'now good that today yet',
    'with': 'me you my friends mom',
    'good': 'morning night job idea',
    'thank': 'you',
    'let\'s': 'go eat play talk watch',
    'will': 'you we be it go',
    'and': 'I then the my a',
    'in': 'the my here bed',
    'on': 'the my TV Monday',
    'at': 'home the work school',
    'for': 'me you lunch dinner the',
  };

  final JsonStore _store;

  /// Word → the words said after it → how often.
  Map<String, Map<String, int>> _learned = {};

  WordPredictor([JsonStore? store])
    : _store = store ?? JsonStore('aac_predictions');

  Future<void> load() async {
    _learned = await _store.load(_parse) ?? _learned;
  }

  static Map<String, Map<String, int>> _parse(Object? json) => {
    for (final MapEntry(:key, :value) in (json as Map<String, dynamic>).entries)
      key: {
        for (final MapEntry(key: word, value: times)
            in (value as Map<String, dynamic>).entries)
          word: times as int,
      },
  };

  Map<String, dynamic> toJson() => {
    for (final MapEntry(:key, :value) in _learned.entries) key: {...value},
  };

  /// Takes over what a backup had learned, in the form [toJson] gives.
  Future<void> replaceAll(Map<String, dynamic> json) {
    _learned = _parse(json);
    return _store.save(_learned);
  }

  /// Remembers the order of the words in a message that was spoken.
  Future<void> learn(List<String> words) async {
    if (words.isEmpty) return;
    var previous = '';
    for (final word in words) {
      final key = previous.toLowerCase();
      // Taken out and put back, so the least recently used word comes first.
      final next = _learned.remove(key) ?? {};
      _learned[key] = next;
      next[word] = (next[word] ?? 0) + 1;
      if (next.length > _maxNext) {
        final rarest = next.entries.reduce((a, b) => b.value < a.value ? b : a);
        next.remove(rarest.key);
      }
      previous = word;
    }
    while (_learned.length > _maxWords) {
      _learned.remove(_learned.keys.first);
    }
    await _store.save(_learned);
  }

  Future<void> forget() {
    _learned = {};
    return _store.save(_learned);
  }

  bool get hasLearned => _learned.isNotEmpty;

  /// Likely words after [previous] that start with [typed], best first. When
  /// there are too few, [known] words fill the list.
  List<String> predict({
    required String previous,
    String typed = '',
    Iterable<String> known = const [],
    int limit = 6,
  }) {
    final start = typed.toLowerCase();
    bool fits(String word) =>
        word.toLowerCase().startsWith(start) && word.toLowerCase() != start;

    final learned =
        (_learned[previous.toLowerCase()] ?? const {}).entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    final found = <String, String>{};
    final likely = [
      for (final word in learned) word.key,
      ...?_common[previous.toLowerCase()]?.split(' '),
      if (start.isEmpty) ..._common['']!.split(' ') else ...known,
    ];
    for (final word in likely) {
      if (fits(word)) found.putIfAbsent(word.toLowerCase(), () => word);
      if (found.length == limit) break;
    }
    return found.values.toList();
  }
}
