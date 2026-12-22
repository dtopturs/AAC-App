import 'dart:convert';
import 'dart:io';

import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/models/starter_phrases.dart';
import 'package:flutter_application_1/services/vocabulary_format.dart';
import 'package:flutter_application_1/services/hangul.dart';
import 'package:flutter_application_1/services/word_index.dart';
import 'package:flutter_application_1/services/word_predictor.dart';
import 'package:flutter_application_1/state/message_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  final starter = readVocabulary(
    jsonDecode(File('assets/vocab/starter.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  final index = WordIndex(starter);

  group('the word index', () {
    test('leads to every word, one press at a time', () {
      expect(index.places.length, greaterThan(1600));
      for (final place in index.places) {
        var page = starter.homePage;
        for (var presses = 0; presses < 5; presses++) {
          final next = page.buttons[place.nextStep(page.id)]!;
          if (next.id == place.button.id) break;
          page = starter.pages[next.targetPageId]!;
        }
        expect(page.buttons, contains(place.button.id));
      }
    });

    test('goes through Home from a page that is not on the way', () {
      final kimchi = index.placeOfWord('kimchi')!;
      expect(kimchi.pageIds, ['home', 'food', 'korean_food']);
      expect(kimchi.nextStep('animals'), isNull);
      expect(kimchi.nextStep('home'), 'home/folder-food');
    });

    test('splits a text into buttons without losing any of it', () {
      final buttons = index.wordsIn('I want kimchi and sushi rolls, please!');
      expect(
        buttons.map((button) => button.spoken.en).join(' '),
        'I want kimchi and sushi rolls, please!',
      );
      expect(buttons[2].picture, index.placeOfWord('kimchi')!.button.picture);
      expect(index.wordsIn('Want i').map((b) => b.label.en), ['Want', 'I']);
      expect(index.wordsIn('  '), isEmpty);
      expect(index.wordsIn('all done').single.label.en, 'all done');
    });

    test('gives most starter phrases pictures', () {
      final phrases = starterPhrases(index);
      expect(phrases.map((p) => p.group).toSet(), hasLength(3));
      final bare = [
        for (final phrase in phrases)
          if (phrase.buttons.every((button) => button.picture == null))
            phrase.textIn('en'),
      ];
      expect(bare, isEmpty);
    });

    test('uses a core word where it already is', () {
      final want = index.placeOfWord('want')!;
      expect(want.nextStep('animals', coreWordIds: {'home/want'}), 'home/want');
    });

    test('finds the nearest exact word first', () {
      final found = index.find('More');
      expect(found.first.button.id, 'home/more');
      expect(index.find('kimc').first.button.label.en, 'kimchi');
      expect(index.find('zzz'), isEmpty);
    });

    test('leaves out what cannot be seen', () {
      final home = starter.homePage;
      final hidden = home.buttons['home/folder-food']!.copyWith(hidden: true);
      final boards = starter.withPage(
        home.copyWith(buttons: {...home.buttons, hidden.id: hidden}, rows: 5),
      );
      final smaller = WordIndex(boards);
      expect(smaller.placeOfWord('kimchi'), isNull);
      expect(smaller.placeOfWord('off'), isNull);
    });
  });

  group('word prediction', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('starts with common words', () {
      final words = WordPredictor();
      expect(words.predict(previous: ''), hasLength(6));
      expect(words.predict(previous: 'I'), contains('want'));
      expect(words.predict(previous: 'I', typed: 'n').first, 'need');
    });

    test('prefers what this person says, and remembers it', () async {
      final words = WordPredictor();
      await words.learn(['I', 'want', 'bibimbap']);
      await words.learn(['I', 'want', 'bibimbap']);
      expect(words.predict(previous: 'want').first, 'bibimbap');
      final reopened = WordPredictor();
      await reopened.load();
      expect(reopened.predict(previous: 'want').first, 'bibimbap');
      await reopened.forget();
      expect(reopened.predict(previous: 'want').first, 'to');
      expect(reopened.hasLearned, isFalse);
    });

    test('fills up with words from the boards while typing', () {
      final words = WordPredictor();
      expect(
        words.predict(previous: '', typed: 'kim', known: ['dog', 'kimchi']),
        ['kimchi'],
      );
      // A finished word is not suggested again.
      expect(
        words.predict(previous: '', typed: 'dog', known: ['dog']),
        isEmpty,
      );
    });

    test('does not grow forever', () async {
      final words = WordPredictor();
      for (var i = 0; i < 700; i++) {
        await words.learn(['a$i', 'b$i']);
      }
      expect(words.predict(previous: 'a0'), isNot(contains('b0')));
      expect(words.predict(previous: 'a699').first, 'b699');
    });
  });

  group('Korean typing', () {
    String typed(String keys) => keys.split('').fold('', typeKey);

    test('letters join into blocks', () {
      expect(typed('ㅁㅜㄹ'), '물');
      expect(typed('ㅁㅜㄹㅣ'), '무리');
      expect(typed('ㄷㅏㄹㄱ'), '닭');
      expect(typed('ㄷㅏㄹㄱㅣ'), '달기');
      expect(typed('ㅎㅘㅈㅏㅇㅅㅣㄹ'), '화장실');
      expect(typed('ㅎㅗㅏㅈㅏㅇㅅㅣㄹ'), '화장실');
      expect(typed('ㅇㅡㅣㅅㅏ'), '의사');
      expect(typed('ㅇㅣㅆㅇㅓㅇㅛ'), '있어요');
      expect(typed('ㅇㅏㅃㅏ'), '아빠');
      expect(typed('ㅋㅋㅋ'), 'ㅋㅋㅋ');
      expect(typed('ㅠㅠ'), 'ㅠㅠ');
      expect(typed('ㅁㅜㄹ?ok'), '물?ok');
    });

    test('delete takes back one key at a time', () {
      expect(deleteKey('닭'), '달');
      expect(deleteKey('무리'), '물');
      expect(deleteKey('화'), '호');
      expect(deleteKey('ㅎ'), '');
      expect(deleteKey(''), '');
      expect(deleteKey('hi'), 'h');
    });

    test('every block can be taken apart and put back', () {
      for (var code = 0xAC00; code <= 0xD7A3; code++) {
        final block = String.fromCharCode(code);
        expect(joinHangul(splitHangul(block)), block);
      }
    });

    test('every Korean word on the boards can be typed', () {
      for (final place in index.places) {
        final word = place.button.label.ko;
        if (word != null) expect(typed(splitHangul(word)), word);
      }
    });

    test('search finds Korean words while they are being typed', () {
      Iterable<String?> found(String text) =>
          index.find(text).map((place) => place.button.label.ko);
      expect(found('물').first, '물');
      expect(found('무'), contains('물'));
      expect(found('화자'), contains('화장실'));
      expect(found('ㅎㅈㅅ'), contains('화장실'));
      expect(found('할수'), contains('할 수 있어요'));
      expect(found('먹다'), contains('먹어요'));
      expect(found('water'), contains('물'));
      expect(found('뷁'), isEmpty);
    });

    test('a typed word gets its picture, also with a particle', () {
      final water = index.placeOfWord('water')!.button;
      expect(index.buttonForTyped('물')!.picture, water.picture);
      final withParticle = index.buttonForTyped('물을')!;
      expect(withParticle.picture, water.picture);
      expect(withParticle.label.of('ko'), '물을');
      // 물 ends in a consonant, so 물를 is no word. 파도 is a wave.
      expect(index.buttonForTyped('물를'), isNull);
      expect(index.buttonForTyped('파도'), isNull);
    });

    test('suggests Korean words, all with a place on the boards', () {
      final words = WordPredictor();
      List<String> next(String previous, [String typed = '']) => words.predict(
        previous: previous,
        typed: typed,
        language: AppLanguage.korean,
        known: [for (final place in index.places) place.button.label.of('ko')],
      );
      expect(next('물').first, '주세요');
      expect(next('강아지'), contains('좋아해요'));
      expect(next('먹어요'), contains('화장실'));
      expect(next('', '무'), contains('물'));
      expect(WordPredictor.koreanWords, isNotEmpty);
      expect([
        for (final word in WordPredictor.koreanWords)
          if (index.placeOfWord(word) == null) word,
      ], isEmpty);
    });
  });

  test('each language only suggests its own learned words', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final words = WordPredictor();
    await words.learn(['water']);
    await words.learn(['커피']);
    final korean = words.predict(previous: '', language: AppLanguage.korean);
    expect(korean.first, '커피');
    expect(korean, isNot(contains('water')));
    expect(words.predict(previous: '').first, 'water');
  });

  group('typing a message', () {
    test('Korean letters build one word', () {
      final message = MessageController();
      'ㅁㅜㄹ'.split('').forEach(message.type);
      expect((message.textIn('ko'), message.buttons.length), ('물', 1));
      message.deleteLetter();
      expect(message.typed, '무');
    });

    test('letters build one word, and a finished word is kept', () {
      final message = MessageController();
      'hi'.split('').forEach(message.type);
      expect((message.textIn('en'), message.typed), ('hi', 'hi'));
      expect(message.previousWord('en'), '');
      message.finishTyping();
      message.type('y');
      expect(message.textIn('en'), 'hi y');
      expect(message.previousWord('en'), 'hi');
      message.deleteLetter();
      expect((message.textIn('en'), message.typed), ('hi', ''));
      message.deleteLetter();
      expect(message.isEmpty, isTrue);
      message.deleteLetter();
      expect(message.isEmpty, isTrue);
    });

    test('picking a word while typing does not join them', () {
      final message = MessageController();
      message.type('a');
      message.add(const AACButton(id: 'x', label: LocalizedText('dog')));
      message.type('b');
      expect(message.textIn('en'), 'a dog b');
    });
  });
}
