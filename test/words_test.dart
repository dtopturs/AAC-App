import 'dart:convert';
import 'dart:io';

import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/models/starter_phrases.dart';
import 'package:flutter_application_1/services/vocabulary_format.dart';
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

  group('the word index', () {
    final index = WordIndex(starter);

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

  group('typing a message', () {
    test('letters build one word, and a finished word is kept', () {
      final message = MessageController();
      'hi'.split('').forEach(message.type);
      expect((message.textIn('en'), message.typed), ('hi', 'hi'));
      expect(message.previousWord, '');
      message.finishTyping();
      message.type('y');
      expect(message.textIn('en'), 'hi y');
      expect(message.previousWord, 'hi');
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
