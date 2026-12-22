import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/models/settings.dart';
import 'package:flutter_application_1/practice/activities.dart';
import 'package:flutter_application_1/practice/korean_activities.dart';
import 'package:flutter_application_1/practice/practice_prompts.dart';
import 'package:flutter_application_1/practice/practice_session.dart';
import 'package:flutter_application_1/practice/turtle_voice.dart';
import 'package:flutter_application_1/services/vocabulary_format.dart';
import 'package:flutter_application_1/services/word_index.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final index = WordIndex(
    readVocabulary(
      jsonDecode(File('assets/vocab/starter.json').readAsStringSync())
          as Map<String, dynamic>,
    ),
  );
  final english = [
    ...thisOrThatSteps,
    for (final trip in dayOutSteps.values) ...trip,
    ...wordHuntSteps,
  ];
  final korean = [
    for (final step in english) ?inKorean(step, index),
    ...koreanMakeItSteps,
  ];

  PracticeSession only(PracticeStep step) =>
      PracticeSession(index, [step], language: AppLanguage.korean);
  PracticeStep stepCalled(String id) => korean.firstWhere((s) => s.id == id);

  /// Buttons for words as they are typed on the Korean keyboard.
  List<AACButton> typed(String text) => [
    for (final word in text.split(' '))
      index.buttonForTyped(word) ??
          AACButton(id: word, label: LocalizedText(word)),
  ];
  PracticeReply say(PracticeSession session, String text) =>
      session.respond(typed(text), spoken: true);

  test('everything the turtle says is in Korean', () {
    // Only "hot or cold" is left out.
    expect(korean.length, english.length - 1 + koreanMakeItSteps.length);
    final leftover = [
      for (final step in korean)
        for (final text in [
          step.say, step.fits, step.related, step.other, step.no, //
        ])
          if (RegExp('[A-Za-z]').hasMatch(text) ||
              !RegExp('[가-힣]').hasMatch(text))
            '${step.id}: $text',
    ];
    expect(leftover, isEmpty);
    expect({for (final step in korean) step.id}, hasLength(korean.length));
  });

  test('every idea and sentence start has a Korean word and a picture', () {
    final missing = {
      for (final step in korean)
        for (final word in [
          ...step.ideas,
          if (step.start.isNotEmpty) step.start,
        ])
          if (index.placeOfWord(word)?.button case final button
              when button?.label.ko == null || button?.picture == null)
            '${step.id}: $word',
    };
    expect(missing, isEmpty);
  });

  test('any word on the boards gets a whole Korean reply', () {
    final words = [
      for (final place in index.places)
        if (place.button.action == ButtonAction.speak) place.button,
    ];
    for (final step in korean) {
      for (final word in words) {
        final reply = only(step).respond([word], spoken: true);
        if (!reply.movesOn) continue;
        expect(reply.text, contains(RegExp('[가-힣]')));
        expect(reply.text, isNot(contains('{')), reason: step.id);
      }
    }
  });

  test('endings fit the word before them', () {
    expect(say(only(stepCalled('cafe/1')), '토끼').text, startsWith('토끼라고'));
    expect(say(only(stepCalled('cafe/1')), '달').text, startsWith('달이라고'));
  });

  test('a word with a particle, or one that sounds the same, is an answer', () {
    final coffee = say(only(stepCalled('cafe/1')), '커피를 주세요');
    expect(coffee.outcome, PracticeOutcome.fits);
    expect(coffee.text, startsWith('커피를!'));

    // 눈 is snow and an eye.
    final session = only(stepCalled('pair/sun'));
    final eye = index.placeOfWord('eye')!.button;
    expect(session.respond([eye], spoken: true).outcome, PracticeOutcome.fits);
    expect(session.results.single.shown!.label.en, 'snow');
  });

  test('a sentence starts with the thing and ends with the verb', () {
    final session = only(stepCalled('make/ko/water'));
    expect(session.startButtons.single.label.ko, '물');
    final reply = say(session, '물 주세요');
    expect(reply.text, startsWith('물 주세요!'));
    expect(session.results.single.said, '주세요');
  });

  test('Korean ways to say no and stop are understood', () {
    PracticeOutcome after(String text) =>
        say(only(stepCalled('cafe/1')), text).outcome;
    for (final no in ['아니요', '싫어요', '커피 싫어해요']) {
      expect(after(no), PracticeOutcome.no, reason: no);
    }
    for (final stop in ['그만', '그만할래요', '이제 그만']) {
      expect(after(stop), PracticeOutcome.leave, reason: stop);
    }
    final dont = index.placeOfWord("don't")!.button;
    expect(
      only(stepCalled('cafe/1'))
          .respond([...typed('그만'), dont], spoken: true)
          .outcome,
      isNot(PracticeOutcome.leave),
    );
  });

  test('a mixed round is in Korean, also after a helper question', () {
    final session = PracticeSession.start(
      index,
      language: AppLanguage.korean,
      own: const [PracticePrompt('오늘 뭐 했어요?', [])],
      random: Random(1),
    )!;
    expect(session.steps, hasLength(3));
    for (final step in session.steps) {
      expect(step.say, isNot(contains(RegExp('[A-Za-z]'))));
    }
    final own = session.steps.firstWhere(
      (step) => step.kind == ActivityKind.question,
    );
    expect(own.fits, '말해 줘서 고마워요.');
  });

  test('the turtle has another Korean voice than the person', () {
    VoiceChoice voice(String name) => VoiceChoice(name, 'ko-KR');
    final voices = [
      for (final name in ['ism', 'kob', 'koc']) voice('ko-kr-x-$name-local'),
    ];
    expect(turtleVoice(voices, null), voices[2]);
    expect(turtleVoice(voices, voices[2]), voices[1]);
  });
}
