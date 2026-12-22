import '../models/aac_models.dart';

const _questionWords = {
  'what', 'where', 'when', 'who', 'why', 'how', 'which', //
};
const _helpers = {
  'can', 'could', 'will', 'would', 'should', 'is', 'are', 'was', 'were', //
  'do', 'does', 'did', 'have', 'has', 'may', 'shall',
};
const _people = {'i', 'you', 'he', 'she', 'we', 'they'};
const _things = {'it', 'this', 'that', 'there'};

const _koreanQuestionWords = {
  '뭐', '무엇', '무슨', '어디', '어디에', '어디서', '어디에서', '누구', '누가', //
  '언제', '왜', '어떻게', '몇', '얼마', '얼마나',
  '뭐예요', '뭐야', '어디예요', '어디야', '누구예요', '누구야', '얼마예요',
};

final _hangul = RegExp('[\u1100-\u11FF\u3130-\u318F\uAC00-\uD7A3]');
final _latin = RegExp('[A-Za-z]');

/// The language of the voice that should say [text]. An English voice can't
/// read Hangul at all, but a Korean one manages an English word in between.
/// Numbers and the like are said in the [usual] language.
AppLanguage languageOf(String text, AppLanguage usual) {
  if (_hangul.hasMatch(text)) return AppLanguage.korean;
  return _latin.hasMatch(text) ? AppLanguage.english : usual;
}

/// About how many English letters take as long to say as [text]. A Korean
/// letter block is a whole syllable.
int spokenLength(String text) =>
    text.length + 2 * _hangul.allMatches(text).length;

/// Whether [words] end or begin like a question. Many Korean endings are the
/// same in questions and answers, so those are left as answers.
bool _isKoreanQuestion(List<String> words) {
  if (words.any(_koreanQuestionWords.contains)) return true;
  final last = words.last;
  if (RegExp(r'[은는인한]가요$').hasMatch(last)) return true;
  if (!last.endsWith('까')) return false;
  if (!last.endsWith('니까')) return true;
  // "합니까" asks, but "하니까" means "because". Only the first has a ㅂ under
  // the letter block before the ending.
  if (last.length < 3) return false;
  final block = last.codeUnitAt(last.length - 3) - 0xAC00;
  return block >= 0 && block % 28 == 17;
}

/// Ends a message with a full stop or question mark. Voices use it to rise or
/// fall at the end, as people do. Single words stay as they are.
String asSentence(String text) {
  final trimmed = text.trim();
  final words = trimmed.toLowerCase().split(RegExp(r'\s+'));
  if (trimmed.isEmpty || RegExp(r'[.?!,:;]$').hasMatch(trimmed)) return text;
  if (_hangul.hasMatch(trimmed)) {
    // One Korean word is often a whole question.
    if (_isKoreanQuestion(words)) return '$trimmed?';
    return words.length < 2 ? text : '$trimmed.';
  }
  if (words.length < 2) return text;
  final [first, second, ...] = words;
  final isQuestion =
      _questionWords.contains(first) ||
      (_helpers.contains(first) &&
          (_people.contains(second) ||
              // "Do it" and "have that" are not questions.
              (_things.contains(second) && first != 'do' && first != 'have')));
  return '$trimmed${isQuestion ? '?' : '.'}';
}
