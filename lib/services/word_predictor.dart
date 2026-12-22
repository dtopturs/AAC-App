import 'package:flutter/foundation.dart';

import '../models/aac_models.dart';
import 'hangul.dart';
import 'json_store.dart';
import 'sentence.dart';

/// Guesses the next word from common words and from what this person has said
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

  /// The same for Korean, where the verb comes last. All are on the boards.
  static const _commonKorean = {
    '저': '배고파요|아파요|피곤해요|목말라요|좋아해요|화장실',
    '우리': '엄마|아빠|집|같이|가요|놀아요',
    '화장실': '가요|어디|지금',
    '물': '주세요|마셔요|더',
    '커피': '주세요|마셔요|더',
    '밥': '주세요|먹어요|더',
    '점심밥': '먹어요|주세요|지금',
    '저녁밥': '먹어요|주세요|지금',
    '아침밥': '먹어요|주세요|지금',
    '더': '주세요|먹어요|마셔요|놀아요|봐요|있어요',
    '배': '아파요|배고파요|주세요',
    '머리': '아파요',
    '엄마': '어디|와요|전화해요|도와주세요|사랑해요|집',
    '아빠': '어디|와요|전화해요|도와주세요|사랑해요|집',
    '친구': '만나요|놀아요|전화해요|같이|좋아해요|어디',
    '집': '가요|있어요|지금',
    '병원': '가요|언제|필요해요',
    '공원': '가요|같이|좋아해요',
    '가게': '가요|같이|지금',
    '음악': '들어요|좋아해요|주세요',
    '영화': '봐요|좋아해요|같이',
    '텔레비전': '봐요|켜요|꺼요',
    '게임': '해요|좋아해요|같이',
    '같이': '가요|놀아요|먹어요|봐요|해요',
    '지금': '가요|먹어요|뭐|아파요|쉬어요|놀아요',
    '오늘': '뭐|가요|좋아요|피곤해요|언제|집',
    '내일': '뭐|가요|만나요|언제|와요',
    '뭐': '해요|먹어요|봐요|있어요|좋아해요|마셔요',
    '어디': '가요|있어요|아파요|앉아요',
    '언제': '가요|와요|먹어요|시작해요|끝내요|자요',
    '누구': '와요|있어요|만나요|전화해요',
    '왜': '가요|슬퍼요|기다려요|그만',
    '어떻게': '해요|가요|사용해요',
    '여기': '있어요|아파요|앉아요|좋아요',
    '저기': '가요|있어요|봐요',
  };
  static const _koreanStarts = '네|아니요|도와주세요|물|화장실|저|뭐|어디';
  static const _afterKoreanNoun = '주세요|좋아해요|싫어해요|있어요|필요해요|더';

  /// Every Korean word above.
  @visibleForTesting
  static Set<String> get koreanWords => {
    ..._commonKorean.keys,
    for (final words in [
      ..._commonKorean.values,
      _koreanStarts,
      _afterKoreanNoun,
    ])
      ...words.split('|'),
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

  /// The usual words after [previous], then ones that fit almost anywhere.
  static List<String> _usual(String previous, AppLanguage language) {
    if (language == AppLanguage.english) {
      return [
        ...?_common[previous.toLowerCase()]?.split(' '),
        ..._common['']!.split(' '),
      ];
    }
    // A verb, which nearly always ends in 요, also ends the sentence.
    final isNewSentence =
        previous.isEmpty || previous == '네' || previous.endsWith('요');
    return [
      ...?_commonKorean[previous]?.split('|'),
      ...(isNewSentence ? _koreanStarts : _afterKoreanNoun).split('|'),
    ];
  }

  /// Likely words after [previous] that start with [typed], best first. When
  /// there are too few, [known] words fill the list.
  List<String> predict({
    required String previous,
    String typed = '',
    Iterable<String> known = const [],
    AppLanguage language = AppLanguage.english,
    int limit = 6,
  }) {
    // Key by key, so that a half-typed 무 suggests 물.
    final start = splitHangul(typed.toLowerCase());
    bool fits(String word) {
      final keys = splitHangul(word.toLowerCase());
      return keys.startsWith(start) && keys != start && word != previous;
    }

    final learned =
        (_learned[previous.toLowerCase()] ?? const {}).entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    final found = <String, String>{};
    final likely = [
      // Both languages learn how messages start.
      for (final word in learned)
        if (languageOf(word.key, language) == language) word.key,
      ..._usual(previous, language),
      if (start.isNotEmpty) ...known,
    ];
    for (final word in likely) {
      if (fits(word)) found.putIfAbsent(word.toLowerCase(), () => word);
      if (found.length == limit) break;
    }
    return found.values.toList();
  }
}
