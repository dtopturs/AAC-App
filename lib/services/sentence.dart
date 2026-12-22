const _questionWords = {
  'what', 'where', 'when', 'who', 'why', 'how', 'which', //
};
const _helpers = {
  'can', 'could', 'will', 'would', 'should', 'is', 'are', 'was', 'were', //
  'do', 'does', 'did', 'have', 'has', 'may', 'shall',
};
const _people = {'i', 'you', 'he', 'she', 'we', 'they'};
const _things = {'it', 'this', 'that', 'there'};

/// Ends a message with a full stop or question mark. Voices use it to rise or
/// fall at the end, as people do. Single words stay as they are.
String asSentence(String text) {
  final trimmed = text.trim();
  final words = trimmed.toLowerCase().split(RegExp(r'\s+'));
  if (words.length < 2 || RegExp(r'[.?!,:;]$').hasMatch(trimmed)) return text;
  final [first, second, ...] = words;
  final isQuestion =
      _questionWords.contains(first) ||
      (_helpers.contains(first) &&
          (_people.contains(second) ||
              // "Do it" and "have that" are not questions.
              (_things.contains(second) && first != 'do' && first != 'have')));
  return '$trimmed${isQuestion ? '?' : '.'}';
}
