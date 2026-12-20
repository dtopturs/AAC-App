import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_application_1/practice/practice_log.dart';
import 'package:flutter_application_1/practice/practice_prompts.dart';
import 'package:flutter_application_1/practice/practice_session.dart';
import 'package:flutter_application_1/services/vocabulary_format.dart';
import 'package:flutter_application_1/services/word_index.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  final starter = readVocabulary(
    jsonDecode(File('assets/vocab/starter.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  final index = WordIndex(starter);

  PracticeSession only(PracticePrompt prompt) => PracticeSession([prompt]);
  const thirsty = PracticePrompt(PracticeKind.situation, 'You are thirsty.', [
    ['want', 'water'],
    ['thirsty'],
  ]);

  test('every built-in prompt can be answered with the starter words', () {
    final missing = <String>{
      for (final word in usefulWords)
        if (index.placeOfWord(word) == null) word,
      for (final prompt in builtInPrompts)
        for (final answer in prompt.answers)
          for (final word in answer)
            if (index.placeOfWord(word) == null) word,
    };
    expect(missing, isEmpty);
  });

  test('a mixed round goes from easy to open, with five prompts', () {
    for (var seed = 0; seed < 30; seed++) {
      final session = PracticeSession.start(index, random: Random(seed))!;
      expect(session.prompts.map((p) => p.kind), [
        PracticeKind.find,
        PracticeKind.phrase,
        PracticeKind.phrase,
        PracticeKind.situation,
        PracticeKind.open,
      ]);
      expect(session.prompts.toSet(), hasLength(5));
    }
  });

  test('prompts that the boards cannot answer are left out', () {
    final home = starter.homePage;
    final tiny = WordIndex(
      starter.copyWith(pages: {'home': home.copyWith(rows: 1)}),
    );
    final session = PracticeSession.start(tiny, kind: PracticeKind.find)!;
    for (final prompt in session.prompts) {
      expect(tiny.placeOfWord(prompt.answers.single.single), isNotNull);
    }
  });

  test('any fitting answer counts, with other words around it', () {
    for (final words in [
      ['I', 'want', 'some', 'water', 'please'],
      ['thirsty'],
      ['WANT', 'Water!'],
    ]) {
      final session = only(thirsty);
      expect(session.respond(words, spoken: true), PracticeResponse.answered);
      expect(session.onTheirOwn, 1);
    }
  });

  test('words in the wrong order or inside other words do not count', () {
    for (final words in [
      ['water', 'want'],
      ['watermelon', 'wanted'],
    ]) {
      final session = only(thirsty);
      expect(session.respond(words, spoken: true), PracticeResponse.tryAgain);
      expect(session.hint, 1);
    }
  });

  test('an unfinished message is not judged until it is spoken', () {
    final session = only(thirsty);
    expect(session.respond(['want'], spoken: false), PracticeResponse.ignore);
    expect(session.hint, 0);
  });

  test('finding a word needs only a tap, and other words are fine', () {
    final session = only(PracticePrompt.find('help'));
    expect(session.respond(['more'], spoken: false), PracticeResponse.ignore);
    expect(session.respond(['help'], spoken: false), PracticeResponse.answered);
  });

  test('saying stop ends practice, unless that was the answer', () {
    expect(
      only(thirsty).respond(['stop'], spoken: true),
      PracticeResponse.leave,
    );
    expect(
      only(PracticePrompt.find('stop')).respond(['stop'], spoken: true),
      PracticeResponse.answered,
    );
  });

  test('stop at the end of any message ends practice', () {
    final open = builtInPrompts.firstWhere((p) => p.kind == PracticeKind.open);
    for (final (prompt, words) in [
      (thirsty, ['like', 'stop']),
      (thirsty, ['I', 'want', 'all done']),
      (open, ['stop']),
    ]) {
      expect(
        only(prompt).respond(words, spoken: true),
        PracticeResponse.leave,
        reason: '$words',
      );
    }
    expect(only(open).respond(['no'], spoken: true), PracticeResponse.answered);
  });

  test('saying the opposite is not taken as the answer', () {
    const like = PracticePrompt(PracticeKind.phrase, 'Say it.', [
      ['I', 'like', 'it'],
    ]);
    const dislike = PracticePrompt(PracticeKind.phrase, 'Say it.', [
      ["don't", 'like', 'it'],
    ]);
    const words = ['I', "don't", 'like', 'it'];
    expect(only(like).respond(words, spoken: true), PracticeResponse.tryAgain);
    expect(
      only(dislike).respond(words, spoken: true),
      PracticeResponse.answered,
    );
  });

  test('open questions accept anything', () {
    final open = builtInPrompts.firstWhere((p) => p.kind == PracticeKind.open);
    expect(
      only(open).respond(['dragon'], spoken: true),
      PracticeResponse.answered,
    );
  });

  test('hints lead to the next word of the answer furthest along', () {
    final session = only(thirsty);
    expect(session.nextWord(index, []), 'want');
    expect(session.nextWord(index, ['I', 'want']), 'water');
    expect(session.nextWord(index, ['thirsty']), isNull);
    for (var i = 0; i < 9; i++) {
      session.showHint();
    }
    expect(session.hint, PracticeSession.maxHint);
    session.respond(['thirsty'], spoken: true);
    expect((session.onTheirOwn, session.withHints), (0, 1));
  });

  test('hearing the prompt again does not count as help', () {
    final session = only(thirsty)..showHint();
    session.respond(['thirsty'], spoken: true);
    expect(session.onTheirOwn, 1);
  });

  test('a round ends after the last prompt, answered or skipped', () {
    final session = PracticeSession([thirsty, PracticePrompt.find('help')]);
    session.next();
    expect((session.number, session.isFinished), (2, false));
    session.respond(['help'], spoken: false);
    expect(session.isFinished, isFalse);
    session.next();
    expect(session.isFinished, isTrue);
    session.next();
    expect(session.results, hasLength(2));
    expect(session.results.first.skipped, isTrue);
  });

  test('skipping the last prompt also ends the round', () {
    final session = only(thirsty)..next();
    expect(session.isFinished, isTrue);
  });

  test('progress and own prompts are remembered', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final log = PracticeLog();
    await log.addPrompt(thirsty);
    await log.add(only(thirsty)..next());
    expect(log.needsWork, ['You are thirsty.']);

    final reopened = PracticeLog();
    await reopened.load();
    expect(reopened.rounds.single.skipped, 1);
    expect(reopened.ownPrompts.single.answers, thirsty.answers);
    // Doing it alone takes it off the list again.
    await reopened.add(only(thirsty)..respond(['thirsty'], spoken: true));
    expect(reopened.needsWork, isEmpty);
    await reopened.removePrompt(reopened.ownPrompts.single);
    expect(reopened.ownPrompts, isEmpty);
  });
}
