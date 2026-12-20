import 'dart:math';

import 'package:flutter/foundation.dart';

import '../services/word_index.dart';
import 'practice_prompts.dart';

/// How a prompt went.
class PracticeResult {
  final PracticePrompt prompt;
  final bool usedHint;
  final bool skipped;

  const PracticeResult(
    this.prompt, {
    this.usedHint = false,
    this.skipped = false,
  });
}

/// What to do after someone says something during practice.
enum PracticeResponse { answered, tryAgain, leave, ignore }

/// One short round of practice.
///
/// There are no points, timers or wrong answers: what doesn't fit simply brings
/// a little more help.
class PracticeSession extends ChangeNotifier {
  static const length = 5;

  /// Repeat the prompt → show the way to the next word → show the answer.
  static const maxHint = 3;

  final List<PracticePrompt> prompts;
  final List<PracticeResult> results = [];
  int _index = 0;
  int _hint = 0;
  bool _answered = false;

  PracticeSession(this.prompts) : assert(prompts.isNotEmpty);

  /// Picks prompts that can be answered with the words on [index]. Null if
  /// there are none. [kind] null means a mix.
  static PracticeSession? start(
    WordIndex index, {
    PracticeKind? kind,
    List<PracticePrompt> own = const [],
    Random? random,
  }) {
    final chance = random ?? Random();
    bool isPossible(PracticePrompt prompt) =>
        prompt.answers.isEmpty ||
        prompt.answers.any((words) => _isOnBoards(index, words));

    final everything = [
      for (final word in usefulWords) PracticePrompt.find(word),
      ...builtInPrompts,
      ...own,
    ];
    final possible = {
      for (final kind in PracticeKind.values)
        kind: [
          for (final prompt in everything)
            if (prompt.kind == kind && isPossible(prompt)) prompt,
        ]..shuffle(chance),
    };
    final chosen = <PracticePrompt>[];
    if (kind != null) {
      chosen.addAll(possible[kind]!.take(length));
    } else {
      // Easier ones first.
      const mix = {
        PracticeKind.find: 1,
        PracticeKind.phrase: 2,
        PracticeKind.situation: 1,
        PracticeKind.open: 1,
      };
      for (final MapEntry(key: kind, value: count) in mix.entries) {
        chosen.addAll(possible[kind]!.take(count));
      }
    }
    return chosen.isEmpty ? null : PracticeSession(chosen);
  }

  static bool _isOnBoards(WordIndex index, List<String> words) =>
      words.every((word) => index.placeOfWord(word) != null);

  PracticePrompt get prompt => prompts[_index];
  int get number => _index + 1;
  int get hint => _hint;

  /// True between answering a prompt and going on to the next.
  bool get isAnswered => _answered;
  bool get isFinished => results.length == prompts.length && !_answered;

  /// Looks at what has been said or picked. Finding a word only needs it to be
  /// picked; everything else needs the whole message to be [spoken].
  PracticeResponse respond(List<String> words, {required bool spoken}) {
    if (_answered || isFinished || words.isEmpty) {
      return PracticeResponse.ignore;
    }
    if (!spoken && prompt.kind != PracticeKind.find) {
      return PracticeResponse.ignore;
    }
    // Practice never gets in the way of meaning it.
    if (spoken && _wantsToStop(words)) return PracticeResponse.leave;
    if (_fits(words)) {
      results.add(PracticeResult(prompt, usedHint: _hint > 1));
      _answered = true;
      notifyListeners();
      return PracticeResponse.answered;
    }
    if (!spoken) return PracticeResponse.ignore;
    showHint();
    return PracticeResponse.tryAgain;
  }

  /// True if the last thing said asks to stop, unless that answers the prompt.
  bool _wantsToStop(List<String> words) {
    final last = _plain(words.last);
    final all = _plain(words.join(' '));
    final asks =
        last == 'stop' ||
        last == 'all done' ||
        // To an open question, "no" is an answer like any other.
        (all == 'no' && prompt.answers.isNotEmpty);
    if (!asks) return false;
    return !prompt.answers.any(
      (answer) => answer.any((word) => _plain(word) == last),
    );
  }

  static const _negations = {"don't", 'not', 'no', 'never', "can't"};

  static int _countNegations(List<String> words) =>
      words.where(_negations.contains).length;

  bool _fits(List<String> words) {
    if (prompt.answers.isEmpty) return true;
    final said = _plain(words.join(' ')).split(' ');
    return prompt.answers.any((answer) {
      final wanted = _plain(answer.join(' ')).split(' ');
      // "I don't like it" is not "I like it".
      if (_countNegations(said) > _countNegations(wanted)) return false;
      var found = 0;
      for (final word in said) {
        if (found < wanted.length && word == wanted[found]) found++;
      }
      return found == wanted.length;
    });
  }

  static String _plain(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r"[^\p{L}\p{N}' ]", unicode: true), '')
      .replaceAll(RegExp(' +'), ' ')
      .trim();

  void showHint() {
    if (_answered || _hint == maxHint) return;
    _hint++;
    notifyListeners();
  }

  /// The answer to help with: the one that is furthest along, among those that
  /// can be made with the words on [index].
  List<String> suggestedAnswer(WordIndex index, List<String> words) {
    var best = const <String>[];
    var most = -1;
    for (final answer in prompt.answers) {
      if (!_isOnBoards(index, answer)) continue;
      final done = _done(answer, words);
      if (done > most) (best, most) = (answer, done);
    }
    return best;
  }

  /// The next word of the suggested answer, or null once all are there.
  String? nextWord(WordIndex index, List<String> words) {
    final answer = suggestedAnswer(index, words);
    final done = _done(answer, words);
    return done < answer.length ? answer[done] : null;
  }

  static int _done(List<String> answer, List<String> words) {
    var done = 0;
    for (final word in words) {
      if (done < answer.length && _plain(word) == _plain(answer[done])) done++;
    }
    return done;
  }

  /// Goes on to the next prompt, or finishes.
  void next() {
    if (isFinished) return;
    if (!_answered) results.add(PracticeResult(prompt, skipped: true));
    _answered = false;
    _hint = 0;
    if (_index < prompts.length - 1) _index++;
    notifyListeners();
  }

  int get onTheirOwn => results.where((r) => !r.usedHint && !r.skipped).length;
  int get withHints => results.where((r) => r.usedHint).length;
}
