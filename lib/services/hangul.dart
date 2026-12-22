/// Turns Korean letters into syllable blocks, as typing does (ㅁ, ㅜ, ㄹ → 물),
/// and back.
library;

const _starts = 'ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ';
const _vowels = 'ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ';

/// What a block can end with. The first is for no ending.
const _ends = ' ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ';

/// Letters typed as two.
const _pairs = {
  'ㅘ': 'ㅗㅏ', 'ㅙ': 'ㅗㅐ', 'ㅚ': 'ㅗㅣ', 'ㅝ': 'ㅜㅓ', 'ㅞ': 'ㅜㅔ', //
  'ㅟ': 'ㅜㅣ', 'ㅢ': 'ㅡㅣ',
  'ㄳ': 'ㄱㅅ', 'ㄵ': 'ㄴㅈ', 'ㄶ': 'ㄴㅎ', 'ㄺ': 'ㄹㄱ', 'ㄻ': 'ㄹㅁ',
  'ㄼ': 'ㄹㅂ', 'ㄽ': 'ㄹㅅ', 'ㄾ': 'ㄹㅌ', 'ㄿ': 'ㄹㅍ', 'ㅀ': 'ㄹㅎ', 'ㅄ': 'ㅂㅅ',
};
final _joined = {
  for (final MapEntry(:key, :value) in _pairs.entries) value: key,
};

const _firstBlock = 0xAC00;
const _lastBlock = 0xD7A3;

bool _isBlock(int code) => code >= _firstBlock && code <= _lastBlock;

String _block(String start, String vowel, [String end = ' ']) =>
    String.fromCharCode(
      _firstBlock +
          (_starts.indexOf(start) * _vowels.length + _vowels.indexOf(vowel)) *
              _ends.length +
          _ends.indexOf(end),
    );

/// The keys that type [text]: 닭 → ㄷㅏㄹㄱ. Other letters stay as they are.
String splitHangul(String text) {
  final keys = StringBuffer();
  for (final code in text.runes) {
    if (!_isBlock(code)) {
      keys.writeCharCode(code);
      continue;
    }
    final block = code - _firstBlock;
    final vowel = _vowels[block ~/ _ends.length % _vowels.length];
    final end = _ends[block % _ends.length].trim();
    keys
      ..write(_starts[block ~/ _ends.length ~/ _vowels.length])
      ..write(_pairs[vowel] ?? vowel)
      ..write(_pairs[end] ?? end);
  }
  return keys.toString();
}

/// Joins typed [keys] into blocks. The opposite of [splitHangul].
String joinHangul(String keys) {
  final text = StringBuffer();
  // The block being put together.
  var start = '';
  var vowel = '';
  var end = '';

  void finish() {
    text.write(
      start.isEmpty || vowel.isEmpty
          ? '$start$vowel'
          : _block(start, vowel, end.isEmpty ? ' ' : end),
    );
    start = vowel = end = '';
  }

  for (final key in keys.split('')) {
    if (_vowels.contains(key)) {
      if (end.isNotEmpty) {
        // The last consonant belongs to the new vowel: 물 + ㅣ → 무리.
        final two = _pairs[end];
        final next = two == null ? end : two[1];
        end = two == null ? '' : two[0];
        finish();
        start = next;
        vowel = key;
      } else if (start.isNotEmpty && vowel.isEmpty) {
        vowel = key;
      } else if (start.isNotEmpty && _joined.containsKey('$vowel$key')) {
        vowel = _joined['$vowel$key']!;
      } else {
        finish();
        vowel = key;
      }
    } else if (_starts.contains(key)) {
      if (start.isNotEmpty && vowel.isNotEmpty) {
        final joined = end.isEmpty ? key : _joined['$end$key'];
        if (joined != null && _ends.contains(joined)) {
          end = joined;
          continue;
        }
      }
      finish();
      start = key;
    } else {
      finish();
      text.write(key);
    }
  }
  finish();
  return text.toString();
}

/// [text] after typing [key].
String typeKey(String text, String key) => joinHangul(splitHangul(text) + key);

/// [text] after taking back the last key.
String deleteKey(String text) {
  final keys = splitHangul(text);
  return keys.isEmpty ? '' : joinHangul(keys.substring(0, keys.length - 1));
}

/// The first letter of each block: 화장실 → ㅎㅈㅅ. Koreans often search so.
String firstLetters(String text) => [
  for (final code in text.runes)
    if (_isBlock(code))
      _starts[(code - _firstBlock) ~/ _ends.length ~/ _vowels.length],
].join();

/// Whether [text] is only consonants, so it can be compared to [firstLetters].
bool isFirstLetters(String text) =>
    text.isNotEmpty && text.split('').every(_starts.contains);

/// Whether a word ends in a consonant, which decides many endings after it.
bool endsInConsonant(String word) {
  if (word.isEmpty) return false;
  final last = word.codeUnitAt(word.length - 1);
  return _isBlock(last) && (last - _firstBlock) % _ends.length != 0;
}

/// Endings for words, by whether the block before them ends in a consonant.
/// Null if it doesn't matter.
const _particles = {
  '을': true, '를': false, '은': true, '는': false, '이': true, '가': false, //
  '에': null, '에서': null, '도': null, '한테': null, '하고': null,
};

/// The word in [text] without a particle such as 을 or 에서, or null if there
/// is none.
String? withoutParticle(String text) {
  for (final MapEntry(key: particle, value: needsEnd) in _particles.entries) {
    if (!text.endsWith(particle) || text.length == particle.length) continue;
    final word = text.substring(0, text.length - particle.length);
    // Many short words just end like this: 파도 is a wave, not 파 + 도.
    if (particle == '도' && word.length == 1) continue;
    if (!_isBlock(word.codeUnitAt(word.length - 1))) continue;
    if (needsEnd == null || needsEnd == endsInConsonant(word)) return word;
  }
  return null;
}
