import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/practice/activities.dart';
import 'package:flutter_application_1/practice/practice_prompts.dart';
import 'package:flutter_application_1/practice/practice_session.dart';
import 'package:flutter_application_1/services/vocabulary_format.dart';
import 'package:flutter_application_1/services/word_index.dart';
import 'package:flutter_test/flutter_test.dart';

/// Words that fit almost any answer.
const _common = [
  'I', 'you', 'want', 'like', "don't", 'help', 'more', 'stop', 'yes', 'no', //
];

void main() {
  final starter = readVocabulary(
    jsonDecode(File('assets/vocab/starter.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  final index = WordIndex(starter);

  final trips = [for (final trip in dayOutSteps.values) ...trip];
  final builtIn = [
    ...thisOrThatSteps,
    ...trips,
    ...wordHuntSteps,
    ...makeItSteps,
  ];
  final own = PracticeStep.own(
    const PracticePrompt('What did you do today?', [
      ['walk'],
    ]),
  );

  /// Every speakable word on the boards, once.
  final everyWord = {
    for (final place in index.places)
      if (place.button.action == ButtonAction.speak)
        place.button.label.en.toLowerCase(): place.button,
  }.values.toList();

  PracticeStep stepCalled(String id) => builtIn.firstWhere((s) => s.id == id);
  PracticeSession only(PracticeStep step, [WordIndex? words]) =>
      PracticeSession(words ?? index, [step]);
  AACButton word(String text) => index.placeOfWord(text)!.button;
  PracticeReply say(PracticeSession session, String text) =>
      session.respond(index.wordsIn(text), spoken: true);
  PracticeReply pick(PracticeSession session, String text) =>
      session.respond(index.wordsIn(text), spoken: false);

  /// One step of each activity.
  final oneOfEach = [
    thisOrThatSteps.first,
    trips.first,
    wordHuntSteps.first,
    makeItSteps.first,
    own,
  ];

  test('every idea, sentence start and folder is on the starter boards', () {
    final missing = <String>{
      for (final step in builtIn) ...[
        for (final idea in step.ideas)
          if (index.placeOfWord(idea) == null) '${step.id}: idea $idea',
        for (final button in index.wordsIn(step.start))
          if (index.placeOfWord(button.label.en) == null)
            '${step.id}: start ${button.label.en}',
        for (final folder in step.folders)
          if (!starter.pages.containsKey(folder)) '${step.id}: folder $folder',
      ],
    };
    expect(missing, isEmpty);
  });

  test('every idea has a picture', () {
    final bare = <String>{
      for (final step in builtIn)
        for (final idea in step.ideas)
          if (index.placeOfWord(idea)?.button.picture == null) idea,
    };
    expect(bare, isEmpty);
  });

  test('there is plenty to practice, and no step id is used twice', () {
    final ids = [for (final step in builtIn) step.id];
    expect(ids.toSet(), hasLength(ids.length));
    expect(thisOrThatSteps.length, greaterThanOrEqualTo(24));
    expect(wordHuntSteps.length, greaterThanOrEqualTo(20));
    expect(makeItSteps.length, greaterThanOrEqualTo(12));
    expect(dayOutSteps.length, greaterThanOrEqualTo(6));
    for (final trip in dayOutSteps.values) {
      expect(trip, hasLength(3));
    }
  });

  test('the turtle is brief and never says anything was wrong', () {
    final scolding = RegExp(
      'wrong|incorrect|try again|oops|mistake',
      caseSensitive: false,
    );
    for (final step in builtIn) {
      expect(
        step.say.trim().split(RegExp(r'\s+')).length,
        lessThanOrEqualTo(8),
        reason: step.say,
      );
      for (final text in [
        step.say,
        step.fits,
        step.related,
        step.other,
        step.no,
      ]) {
        expect(text, isNot(matches(scolding)), reason: step.id);
      }
    }
  });

  test('any word on the boards is an answer', () {
    const fine = {
      PracticeOutcome.fits,
      PracticeOutcome.other,
      PracticeOutcome.no,
      PracticeOutcome.moreIdeas,
      PracticeOutcome.leave,
    };
    final failures = <String>[];
    for (final (i, step) in [
      ...thisOrThatSteps,
      ...trips,
      ...makeItSteps,
      own,
    ].indexed) {
      // All the words take too long for every step, so each step has every
      // third one, a different third from its neighbour's. The words
      // said most and those in its own sentence start are always tried.
      final sample = {
        for (var at = i % 3; at < everyWord.length; at += 3) everyWord[at],
        for (final word in _common) index.placeOfWord(word)!.button,
        ...index.wordsIn(step.start),
      };
      for (final button in sample) {
        final reply = only(step).respond([button], spoken: true);
        if (!fine.contains(reply.outcome) || reply.text.contains('{}')) {
          failures.add(
            '${step.id} + "${button.label.en}": '
            '${reply.outcome.name} "${reply.text}"',
          );
        }
      }
    }
    expect(failures, isEmpty);
  });

  /// Words that are not what [hunt] is looking for.
  List<AACButton> othersFor(PracticeStep hunt) => everyWord
      .where(
        (button) =>
            only(hunt).respond([button], spoken: false).outcome ==
            PracticeOutcome.keepLooking,
      )
      .take(2)
      .toList();

  test('a hunt is done when a fitting word is found', () {
    for (final hunt in wordHuntSteps) {
      final session = only(hunt);
      final reply = session.respond([word(hunt.usual)], spoken: false);
      expect(reply.outcome, PracticeOutcome.fits, reason: hunt.id);
      expect(reply.text, isNot(contains('{}')), reason: hunt.id);
      expect(session.results.single.help, 0, reason: hunt.id);
    }
  });

  test('two other words finish a hunt too, showing what was looked for', () {
    for (final hunt in wordHuntSteps) {
      final others = othersFor(hunt);
      expect(others, hasLength(2), reason: hunt.id);
      final session = only(hunt);

      final first = session.respond([others[0]], spoken: false);
      expect(first.outcome, PracticeOutcome.keepLooking, reason: hunt.id);
      expect(session.help, 2, reason: hunt.id);
      expect(session.isAnswered, isFalse);

      final second = session.respond([others[1]], spoken: false);
      expect(second.movesOn, isTrue, reason: hunt.id);
      expect('${first.text}${second.text}', isNot(contains('{}')));
      final result = session.results.single;
      expect(result.said, others[1].label.en, reason: hunt.id);
      expect(result.shown!.id, word(hunt.usual).id, reason: hunt.id);
      expect(result.help, PracticeSession.maxHelp);
    }
  });

  test('no is respected and shows nothing', () {
    for (final text in ['no', "don't want coffee"]) {
      for (final step in [
        thisOrThatSteps.first,
        stepCalled('cafe/1'),
        stepCalled('make/I want'),
      ]) {
        final session = only(step);
        final reply = say(session, text);
        expect(reply.outcome, PracticeOutcome.no, reason: '${step.id} $text');
        expect(reply.text, step.no);
        expect(session.results.single.shown, isNull);
      }
    }
  });

  test('the no in a sentence start is not taken as no', () {
    final session = only(stepCalled("make/I don't like"));
    final reply = session.respond([
      ...session.startButtons,
      word('spider'),
    ], spoken: true);
    expect(reply.outcome, PracticeOutcome.fits);
    expect(session.results.single.said, 'spider');
    expect(session.results.single.shown!.id, word('spider').id);
  });

  test('a picked "don\'t" waits for the rest', () {
    final session = only(stepCalled('cafe/1'));
    expect(pick(session, "don't").outcome, PracticeOutcome.wait);
    expect(session.results, isEmpty);
  });

  test('little words wait until the answer is picked', () {
    final session = only(stepCalled('cafe/1'));
    for (final text in ['I', 'I want', 'the', 'I want the']) {
      expect(pick(session, text).outcome, PracticeOutcome.wait, reason: text);
    }
    expect(pick(session, 'I want coffee').outcome, PracticeOutcome.fits);
    expect(session.results.single.shown!.label.en.toLowerCase(), 'coffee');
  });

  test('a related word from a fitting folder works', () {
    final step = stepCalled('cafe/1');
    final reply = pick(only(step), 'pizza');
    expect(reply.outcome, PracticeOutcome.fits);
    expect(reply.text, step.related.replaceFirst('{}', 'Pizza'));
  });

  test('a word added later fits, even in a new folder inside a folder', () {
    BoardPage withButton(BoardPage page, AACButton button) => page.copyWith(
      rows: page.rows + 1,
      slots: [
        for (var row = 0; row < page.rows; row++)
          row < page.slots.length ? page.slots[row] : <String?>[],
        [button.id],
      ],
      buttons: {...page.buttons, button.id: button},
    );
    const added = AACButton(
      id: 'new-word',
      label: LocalizedText('quiche'),
      wordType: WordType.noun,
    );
    const folder = AACButton(
      id: 'new-folder',
      label: LocalizedText('brunch'),
      action: ButtonAction.openFolder,
      targetPageId: 'brunch',
    );
    const inside = BoardPage(
      id: 'brunch',
      name: LocalizedText('brunch'),
      rows: 1,
      columns: 1,
      slots: [
        ['new-word'],
      ],
      buttons: {'new-word': added},
    );
    final food = starter.pages['food']!;
    for (final boards in [
      starter.withPage(withButton(food, added)),
      starter.withPage(withButton(food, folder)).withPage(inside),
    ]) {
      final session = only(stepCalled('cafe/1'), WordIndex(boards));
      final reply = session.respond([added], spoken: false);
      expect(reply.outcome, PracticeOutcome.fits);
    }
  });

  test('saying stop or all done always leaves', () {
    for (final step in [...builtIn, own]) {
      for (final text in ['stop', 'all done']) {
        expect(
          say(only(step), text).outcome,
          PracticeOutcome.leave,
          reason: '${step.id} $text',
        );
      }
    }
  });

  test('picking stop without speaking it does not leave', () {
    for (final step in oneOfEach) {
      for (final text in ['stop', 'all done']) {
        expect(
          pick(only(step), text).outcome,
          isNot(PracticeOutcome.leave),
          reason: '${step.id} $text',
        );
      }
    }
  });

  test('a mixed round starts with this or that, then two other kinds', () {
    for (var seed = 0; seed < 30; seed++) {
      final kinds = PracticeSession.start(
        index,
        random: Random(seed),
      )!.steps.map((step) => step.kind).toList();
      expect(kinds, hasLength(3));
      expect(kinds.first, ActivityKind.thisOrThat);
      expect(kinds.toSet(), hasLength(3));
    }
  });

  test('a day out is one trip in order', () {
    for (var seed = 0; seed < 30; seed++) {
      final session = PracticeSession.start(
        index,
        kind: ActivityKind.dayOut,
        random: Random(seed),
      )!;
      expect(session.trip, isNotNull);
      expect(
        session.steps.map((step) => step.id),
        dayOutSteps[session.trip]!.map((step) => step.id),
      );
    }
    expect(PracticeSession.start(index, random: Random(1))!.trip, isNull);
  });

  test('nothing comes back until everything else has been used', () {
    for (final (kind, all) in [
      (ActivityKind.thisOrThat, thisOrThatSteps),
      (ActivityKind.dayOut, trips),
      (ActivityKind.wordHunt, wordHuntSteps),
      (ActivityKind.makeIt, makeItSteps),
    ]) {
      final recent = <String>[];
      final random = Random(7);
      while (recent.length < all.length) {
        final session = PracticeSession.start(
          index,
          kind: kind,
          recent: recent,
          random: random,
        )!;
        final unused = all.length - recent.length;
        final ids = [for (final step in session.steps) step.id];
        expect(
          ids.where((id) => !recent.contains(id)),
          hasLength(min(unused, PracticeSession.length)),
          reason: kind.name,
        );
        recent.addAll(ids);
      }
    }
  });

  test('a kind with no words on the boards gives nothing', () {
    final home = starter.homePage;
    final empty = WordIndex(
      starter.copyWith(pages: {home.id: home.copyWith(buttons: const {})}),
    );
    for (final kind in ActivityKind.values) {
      expect(PracticeSession.start(empty, kind: kind), isNull);
    }
    expect(PracticeSession.start(empty), isNull);
  });

  test('a helper question joins the mix and accepts anything spoken', () {
    const prompt = PracticePrompt('How was lunch?', [], reply: 'I see.');
    for (var seed = 0; seed < 10; seed++) {
      final session = PracticeSession.start(
        index,
        own: [prompt],
        random: Random(seed),
      )!;
      expect(session.steps[1].kind, ActivityKind.question);
    }
    final session = only(PracticeStep.own(prompt));
    expect(pick(session, 'spider').outcome, PracticeOutcome.wait);
    final reply = say(session, 'spider');
    expect((reply.outcome, reply.text), (PracticeOutcome.fits, 'I see.'));
    expect(session.results.single.said, 'spider');
  });

  test('a round ends after the last step, answered or skipped', () {
    final step = stepCalled('cafe/1');
    final session = PracticeSession(index, [step, step, step])..help = 1;
    say(session, 'tea');
    expect(session.isFinished, isFalse);
    session.next();
    session.help = 2;
    session.next();
    expect((session.number, session.isFinished), (3, false));
    say(session, 'water');
    session.next();
    expect(session.isFinished, isTrue);
    session.next();

    expect(session.results.map((r) => r.said.toLowerCase()), [
      'tea',
      '',
      'water',
    ]);
    expect(session.results.map((r) => r.shown?.label.en.toLowerCase()), [
      'tea',
      null,
      'water',
    ]);
    expect(session.results.map((r) => r.help), [1, 2, 0]);
    expect(session.results[1].skipped, isTrue);
  });

  test('skipping the last step also ends the round', () {
    final session = only(thisOrThatSteps.first)..next();
    expect(session.isFinished, isTrue);
  });

  test('questions saved by the old version still load', () {
    for (final kind in ['find', 'phrase', 'situation', 'open']) {
      final prompt = PracticePrompt.fromJson({
        'kind': kind,
        'text': 'You are thirsty.',
        'answers': [
          ['want', 'water'],
        ],
        'reply': 'Here you go.',
      });
      expect(prompt.text, 'You are thirsty.');
      expect(prompt.answers, [
        ['want', 'water'],
      ]);
      expect(prompt.reply, 'Here you go.');
    }
  });

  test('what someone said is remembered, not what the turtle brought', () {
    final session = PracticeSession(index, dayOutSteps[Place.movie]!);
    session.respond(index.wordsIn('more'), spoken: true);
    expect(session.results.single.word?.label.en, 'more');
    expect(session.results.single.shown?.label.en, 'cartoon');
  });

  test('stop leaves from anywhere in a sentence, but not after "don\'t"', () {
    PracticeOutcome say(List<String> words) =>
        PracticeSession(index, [makeItSteps.first]).respond([
          for (final w in words) ...index.wordsIn(w),
        ], spoken: true).outcome;
    expect(say(['I', 'want', 'stop', 'now']), PracticeOutcome.leave);
    expect(say(['I', 'want', 'all done', 'now']), PracticeOutcome.leave);
    expect(say(["don't", 'stop']), isNot(PracticeOutcome.leave));
  });

  test('a hunt counts typed words when they are spoken, but only once', () {
    final session = PracticeSession(index, [
      wordHuntSteps.firstWhere((step) => step.usual == 'dog'),
    ]);
    final tea = index.wordsIn('tea');
    expect(
      session.respond(tea, spoken: true).outcome,
      PracticeOutcome.keepLooking,
    );
    expect(session.respond(tea, spoken: true).outcome, PracticeOutcome.wait);
    expect(
      session.respond(index.wordsIn('cat'), spoken: true).outcome,
      PracticeOutcome.fits,
    );
  });
}
