import 'dart:math';

import '../models/aac_models.dart';
import '../services/word_index.dart';
import 'activities.dart';
import 'practice_prompts.dart';

/// How the turtle takes what someone says. None of them means "wrong".
enum PracticeOutcome {
  /// One of the words that fit well, or from a folder that does.
  fits,

  /// Something else entirely. It is repeated back, and the round goes on.
  other,

  /// "No" or "don't want", which is respected.
  no,

  /// "Something else": more ideas, please.
  moreIdeas,

  /// In a word hunt, another word than the one to find.
  keepLooking,

  /// They want to stop.
  leave,

  /// Not finished talking yet, or already answered.
  wait,
}

class PracticeReply {
  final PracticeOutcome outcome;

  /// What the turtle says. Empty if nothing.
  final String text;

  const PracticeReply(this.outcome, [this.text = '']);

  /// Whether the step is done.
  bool get movesOn => const {
    PracticeOutcome.fits,
    PracticeOutcome.other,
    PracticeOutcome.no,
  }.contains(outcome);
}

/// How one step went.
class StepResult {
  final PracticeStep step;

  /// What was said, or '' if the step was skipped.
  final String said;

  /// What appears in the picture. Null for "no" and skipped steps.
  final AACButton? shown;

  /// How much help was used, from 0 to [PracticeSession.maxHelp].
  final int help;

  /// The word they said that mattered most. Null for "no" and skipped steps.
  final AACButton? word;

  const StepResult(
    this.step, {
    this.said = '',
    this.shown,
    this.word,
    this.help = 0,
  });

  bool get skipped => said.isEmpty;
}

/// One short round of practice. There are no points, timers or wrong answers.
class PracticeSession {
  static const length = 3;

  /// Ideas → the way there → saying it together.
  static const maxHelp = 3;

  /// How many other words a hunt goes on for before the turtle shows the way
  /// to the end.
  static const _otherWords = 2;

  /// What was chosen in the menu. Null means a mix.
  final ActivityKind? kind;
  final WordIndex index;
  final List<PracticeStep> steps;
  final List<StepResult> results = [];
  int _at = 0;
  int _others = 0;

  /// The last word a hunt has taken into account.
  AACButton? _counted;
  int help = 0;
  bool _answered = false;

  PracticeSession(this.index, this.steps, {this.kind})
    : assert(steps.isNotEmpty);

  /// Picks steps that work with the boards, avoiding [recent] ones. Null if
  /// there are none.
  static PracticeSession? start(
    WordIndex index, {
    ActivityKind? kind,
    List<PracticePrompt> own = const [],
    List<String> recent = const [],
    Random? random,
  }) {
    final chance = random ?? Random();

    /// Unused ones first, then the ones from longest ago.
    List<T> fresh<T>(Iterable<T> all, String Function(T) id) {
      final shuffled = [...all]..shuffle(chance);
      final order = {
        for (final item in shuffled) item: recent.lastIndexOf(id(item)),
      };
      final places = {for (final (i, item) in shuffled.indexed) item: i};
      return shuffled..sort((a, b) {
        final byAge = order[a]!.compareTo(order[b]!);
        return byAge != 0 ? byAge : places[a]!.compareTo(places[b]!);
      });
    }

    List<PracticeStep> steps(Iterable<PracticeStep> all) =>
        fresh(all.where((step) => _works(index, step)), (step) => step.id);
    final trips = fresh(
      dayOutSteps.values.where(
        (steps) => steps.every((step) => _works(index, step)),
      ),
      (steps) => steps.first.id,
    );
    final possible = {
      ActivityKind.thisOrThat: steps(thisOrThatSteps),
      ActivityKind.dayOut: trips.firstOrNull ?? const <PracticeStep>[],
      ActivityKind.wordHunt: steps(wordHuntSteps),
      ActivityKind.makeIt: steps(makeItSteps),
      ActivityKind.question: steps(own.map(PracticeStep.own)),
    };
    final List<PracticeStep> chosen;
    if (kind != null) {
      chosen = possible[kind]!.take(length).toList();
    } else {
      // Easy to begin with, and then never the same thing twice.
      final rest = [
        for (final kind in ActivityKind.values)
          if (kind != ActivityKind.thisOrThat && possible[kind]!.isNotEmpty)
            kind,
      ]..shuffle(chance);
      // What a helper asks matters most.
      if (rest.remove(ActivityKind.question)) {
        rest.insert(0, ActivityKind.question);
      }
      chosen = [
        for (final kind in [ActivityKind.thisOrThat, ...rest])
          ...possible[kind]!.take(1),
      ].take(length).toList();
    }
    return chosen.isEmpty ? null : PracticeSession(index, chosen, kind: kind);
  }

  /// Whether enough of its words are on the boards.
  static bool _works(WordIndex index, PracticeStep step) =>
      step.kind == ActivityKind.question ||
      (index.placeOfWord(step.usual) != null &&
          _ideas(index, step).length >=
              switch (step.kind) {
                ActivityKind.wordHunt => 1,
                _ => 2,
              });

  static List<String> _ideas(WordIndex index, PracticeStep step) => [
    for (final idea in step.ideas)
      if (step.kind == ActivityKind.question || index.placeOfWord(idea) != null)
        idea,
  ];

  PracticeStep get step => steps[_at];
  int get number => _at + 1;
  bool get isAnswered => _answered;
  bool get isFinished => results.length == steps.length && !_answered;

  /// The place, if the whole round is one trip.
  Place? get trip => kind == ActivityKind.dayOut ? steps.first.place : null;

  /// What can be shown as pictures for this step.
  List<String> get ideas => _ideas(index, step);

  /// Looks at the message so far. While it isn't [spoken], only words that are
  /// clearly an answer count, so nobody is cut off in the middle.
  PracticeReply respond(List<AACButton> message, {required bool spoken}) {
    // "Let's play" is a button too, and all that was said when it is alone.
    final said = spoken && message.length == 1
        ? message
        : _withoutStart(message);
    if (isFinished || said.isEmpty) {
      return const PracticeReply(PracticeOutcome.wait);
    }
    // Practice never gets in the way of meaning it, even after an answer.
    if (_wantsToStop(said)) {
      return PracticeReply(
        spoken ? PracticeOutcome.leave : PracticeOutcome.wait,
      );
    }
    if (_answered) return const PracticeReply(PracticeOutcome.wait);
    if (step.kind == ActivityKind.wordHunt) return _hunt(said);

    final fitting = said.reversed.where(_fits).firstOrNull;
    if (_isNo(said)) {
      // "Don't" is only the start of something.
      final isWhole = said.length == 1 && _plain(said.single.label.en) == 'no';
      if (!spoken && !isWhole && fitting == null) {
        return const PracticeReply(PracticeOutcome.wait);
      }
      return _answer(PracticeOutcome.no, step.no, said, null);
    }
    if (_plain(said.last.label.en) == 'something else' && fitting == null) {
      if (ideas.length > 3) {
        return const PracticeReply(PracticeOutcome.moreIdeas);
      }
    }
    if (step.kind == ActivityKind.question) {
      if (!spoken) return const PracticeReply(PracticeOutcome.wait);
      return _answer(PracticeOutcome.fits, step.fits, said, said.last);
    }
    if (fitting != null) {
      return _answer(
        PracticeOutcome.fits,
        _isIdea(fitting) ? step.fits : step.related,
        said,
        fitting,
      );
    }
    final word = said.reversed.where(saysSomething).firstOrNull ?? said.last;
    if (step.kind == ActivityKind.makeIt) {
      // Little words such as "the" are on the way to something.
      if (!spoken && !saysSomething(said.last)) {
        return const PracticeReply(PracticeOutcome.wait);
      }
      return _answer(PracticeOutcome.fits, step.other, said, word);
    }
    if (!spoken) return const PracticeReply(PracticeOutcome.wait);
    return _answer(
      PracticeOutcome.other,
      step.other,
      said,
      // The turtle brings what it said it would.
      step.kind == ActivityKind.dayOut
          ? index.placeOfWord(step.usual)?.button
          : word,
      echo: word,
    );
  }

  PracticeReply _hunt(List<AACButton> said) {
    final word = said.last;
    // Words count when they are picked, so speaking them changes nothing. Only
    // typed words and phrases are new.
    if (identical(word, _counted)) {
      return const PracticeReply(PracticeOutcome.wait);
    }
    _counted = word;
    if (_fits(word)) {
      return _answer(PracticeOutcome.fits, step.fits, [word], word);
    }
    _others++;
    final about = _fill(step.other, word);
    if (_others < _otherWords) {
      help = max(help, 2);
      return PracticeReply(
        PracticeOutcome.keepLooking,
        '$about Now follow the ring.',
      );
    }
    help = maxHelp;
    final usual = index.placeOfWord(step.usual)?.button ?? word;
    final reply = _answer(PracticeOutcome.other, '', [word], usual, echo: word);
    return PracticeReply(
      reply.outcome,
      '$about And here is ${_inline(usual)}.',
    );
  }

  PracticeReply _answer(
    PracticeOutcome outcome,
    String text,
    List<AACButton> said,
    AACButton? shown, {
    AACButton? echo,
  }) {
    final word = echo ?? shown;
    results.add(
      StepResult(
        step,
        said: said.map((button) => button.label.en).join(' '),
        shown: shown,
        word: word,
        help: help,
      ),
    );
    _answered = true;
    return PracticeReply(outcome, word == null ? text : _fill(text, word));
  }

  /// Puts what was said into a reply.
  static String _fill(String text, AACButton word) {
    final said = _inline(word);
    return text.startsWith('{}')
        ? text.replaceFirst('{}', said[0].toUpperCase() + said.substring(1))
        : text.replaceFirst('{}', said);
  }

  static String _inline(AACButton word) =>
      word.label.en.trim().replaceFirst(RegExp(r'(?<=.)[.,!?]+$'), '');

  List<AACButton> _withoutStart(List<AACButton> message) {
    final start = startButtons;
    if (message.length < start.length) return message;
    for (final (i, button) in start.indexed) {
      if (message[i].label.en != button.label.en) return message;
    }
    return message.sublist(start.length);
  }

  /// The words that are already there.
  List<AACButton> get startButtons =>
      step.start.isEmpty ? const [] : index.wordsIn(step.start);

  bool _isIdea(AACButton button) {
    final word = _plain(button.label.en);
    return step.ideas.any((idea) => _plain(idea) == word) ||
        step.words.any((other) => _plain(other) == word);
  }

  bool _fits(AACButton button) {
    if (_isIdea(button)) return true;
    if (step.folders.isEmpty) return false;
    final word = _plain(button.label.en);
    // The same word can be on several pages.
    return index.places.any(
      (place) =>
          place.pageIds.any(step.folders.contains) &&
          (place.button.id == button.id ||
              _plain(place.button.label.en) == word),
    );
  }

  /// Whether it is more than a little word such as "the" or "I".
  static bool saysSomething(AACButton button) => const {
    WordType.noun,
    WordType.verb,
    WordType.adjective,
    WordType.adverb,
    WordType.social,
  }.contains(button.wordType);

  /// True if "stop" or "all done" is anywhere in it, unless that answers the
  /// step or is about not stopping.
  bool _wantsToStop(List<AACButton> said) {
    final words = [for (final button in said) _plain(button.label.en)];
    if (step.ideas.map(_plain).contains(words.join(' '))) return false;
    for (final (i, word) in words.indexed) {
      if (word != 'stop' && word != 'all done') continue;
      final isNegated = i > 0 && const {"don't", 'not'}.contains(words[i - 1]);
      if (!isNegated && !_isIdea(said[i])) return true;
    }
    return false;
  }

  static const _negations = {"don't", 'not', 'no', 'never', 'nothing'};

  bool _isNo(List<AACButton> said) => said.any(
    (button) =>
        !_isIdea(button) &&
        _plain(button.label.en).split(' ').any(_negations.contains),
  );

  static String _plain(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r"[^\p{L}\p{N}' ]", unicode: true), '')
      .replaceAll(RegExp(' +'), ' ')
      .trim();

  /// Goes on to the next step, or finishes.
  void next() {
    if (isFinished) return;
    if (!_answered) results.add(StepResult(step, help: help));
    _answered = false;
    _others = 0;
    _counted = null;
    help = 0;
    if (_at < steps.length - 1) _at++;
  }
}
