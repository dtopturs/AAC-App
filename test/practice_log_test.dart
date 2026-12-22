import 'dart:convert';
import 'dart:math';

import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/practice/activities.dart';
import 'package:flutter_application_1/practice/practice_log.dart';
import 'package:flutter_application_1/practice/practice_prompts.dart';
import 'package:flutter_application_1/practice/practice_rewards.dart';
import 'package:flutter_application_1/practice/practice_session.dart';
import 'package:flutter_application_1/services/json_store.dart';
import 'package:flutter_application_1/services/word_index.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// A device that can't save.
class FullStore extends JsonStore {
  FullStore() : super('aac_practice');

  @override
  Future<void> save(Object? json) => Future.error(StateError('full'));
}

PracticeStep step(String id, {Place? place}) => PracticeStep(
  id: id,
  kind: ActivityKind.thisOrThat,
  say: id,
  ideas: const ['tea'],
  place: place,
  fits: '',
  other: '',
);

AACButton button(String word) =>
    AACButton(id: word, label: LocalizedText(word));

/// A round with [results] already in it.
PracticeSession round(
  List<StepResult> results, {
  ActivityKind? kind,
  Place? place,
}) => PracticeSession(
  WordIndex(
    const Vocabulary(
      homePageId: 'home',
      pages: {
        'home': BoardPage(
          id: 'home',
          name: LocalizedText('Home'),
          rows: 0,
          columns: 0,
          slots: [],
          buttons: {},
        ),
      },
    ),
  ),
  [step('first', place: place)],
  kind: kind,
)..results.addAll(results);

StepResult said(String word, {String id = 'a', int help = 0}) =>
    StepResult(step(id), said: word, word: button(word), help: help);

Postcard card(int i) => Postcard(
  time: DateTime(2026, 1, 1, 0, i),
  title: 'card $i',
  place: Place.cafe,
  words: const [PostcardWord('tea', null)],
);

Future<PracticeLog> reopen() async {
  final log = PracticeLog();
  await log.load();
  return log;
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('a round is remembered with its postcard', () async {
    final log = PracticeLog();
    await log.add(
      round([
        said('tea'),
        said('cake', id: 'b', help: 2),
        StepResult(step('c'), help: 1),
        StepResult(step('d'), said: 'no'),
      ]),
      postcard: card(1),
      now: DateTime(2026, 2, 3),
    );

    final again = await reopen();
    final saved = again.rounds.single;
    expect(saved.time, DateTime(2026, 2, 3));
    expect(saved.onTheirOwn, 2);
    expect(saved.withHints, 1);
    expect(saved.skipped, 1);
    expect(saved.title, 'A bit of everything');
    expect(saved.words, ['tea', 'cake', 'no']);
    expect(again.recent, ['a', 'b', 'c', 'd']);
    expect([for (final word in again.favoriteWords) word.key], ['cake', 'tea']);
    expect(again.postcards.single.spoken, 'card 1. tea');
    expect(jsonEncode(again.toJson()), jsonEncode(log.toJson()));
  });

  test('a round is named after what was chosen, or where it went', () async {
    final log = PracticeLog();
    await log.add(round([said('tea')], kind: ActivityKind.wordHunt));
    expect(log.rounds.first.title, 'Word hunt');
    await log.add(
      round([said('tea')], kind: ActivityKind.dayOut, place: Place.cafe),
    );
    expect(log.rounds.first.title, 'At the cafe');
  });

  test('a round nothing happened in is not kept', () async {
    final log = PracticeLog();
    await log.add(round([]), postcard: card(1));
    expect(log.rounds, isEmpty);
    expect(log.postcards, isEmpty);
    expect(await SharedPreferencesAsync().getString('aac_practice'), isNull);
  });

  test('old things make way for new ones', () async {
    final log = PracticeLog();
    for (var i = 0; i < 205; i++) {
      await log.add(round([said('word$i', id: 'step$i')]), postcard: card(i));
    }
    expect(log.rounds, hasLength(200));
    expect(log.rounds.first.words, ['word204']);
    expect(log.postcards, hasLength(60));
    expect(log.postcards.first.title, 'card 204');
    expect(log.recent, hasLength(40));
    expect(log.recent.first, 'step165');
    expect(log.favoriteWords, hasLength(12));

    await log.add(round([said('tea', id: 'step170')]));
    expect(log.recent, hasLength(40));
    expect(log.recent.last, 'step170');
    expect(log.recent.where((id) => id == 'step170'), hasLength(1));
  });

  test('the turtle wears one thing in each spot', () async {
    final log = PracticeLog();
    await log.toggle(TurtleItem.cap);
    expect(log.wearing, isEmpty);
    await log.own(TurtleItem.cap);
    await log.own(TurtleItem.redScarf);
    await log.own(TurtleItem.beanie);
    expect(log.wearing, {TurtleItem.redScarf, TurtleItem.beanie});
    await log.toggle(TurtleItem.cap);
    expect(log.wearing, {TurtleItem.redScarf, TurtleItem.cap});
    await log.toggle(TurtleItem.cap);
    expect(log.wearing, {TurtleItem.redScarf});

    final again = await reopen();
    expect(again.owned, log.owned);
    expect(again.wearing, log.wearing);
  });

  test('new things are offered first, from different spots', () async {
    final log = PracticeLog();
    for (var seed = 0; seed < 20; seed++) {
      final choices = log.choices(Random(seed));
      expect({for (final item in choices) item.spot}, hasLength(3));
    }
    for (final item in TurtleItem.values.skip(1)) {
      await log.own(item);
    }
    final choices = log.choices(Random(1));
    expect(choices.toSet(), hasLength(3));
    expect(choices.first, TurtleItem.values.first);
    await log.own(TurtleItem.values.first);
    expect(log.choices(Random(1)).toSet(), hasLength(3));
  });

  test('practice saved by the previous version loads fully', () async {
    await SharedPreferencesAsync().setString(
      'aac_practice',
      jsonEncode({
        'rounds': [
          {'time': 0, 'own': 2, 'hints': 1, 'skipped': 0},
        ],
        'own': [
          {
            'kind': 'open',
            'text': 'What now?',
            'answers': <Object>[],
            'reply': 'Nice.',
          },
        ],
        'needsWork': {'What now?': 2},
      }),
    );
    final log = await reopen();
    expect(log.rounds.single.onTheirOwn, 2);
    expect(log.rounds.single.title, '');
    expect(log.rounds.single.words, isEmpty);
    expect(log.ownPrompts.single.text, 'What now?');
    expect(log.postcards, isEmpty);
  });

  test('unknown names are left out, and the rest is kept', () async {
    final log = PracticeLog();
    await log.replaceAll({
      'owned': ['cap', 'jetpack'],
      'wearing': ['jetpack', 'cap', 'beanie'],
      'postcards': [
        {
          'time': 0,
          'title': 'Trip',
          'place': 'moon',
          'words': [
            {
              'text': 'tea',
              'picture': {'source': 'hologram', 'id': '1'},
            },
          ],
        },
      ],
    });
    expect(log.owned, {TurtleItem.cap});
    expect(log.wearing, {TurtleItem.cap});
    expect(log.postcards.single.place, isNull);
    expect(log.postcards.single.words.single.text, 'tea');
  });

  test('damaged practice changes nothing', () async {
    final log = PracticeLog();
    await log.addPrompt(const PracticePrompt('Kept?', []));
    await expectLater(
      log.replaceAll({'own': <Object>[], 'words': 'broken'}),
      throwsA(isA<TypeError>()),
    );
    expect(log.ownPrompts.single.text, 'Kept?');
  });

  test('what could not be saved is still remembered for now', () async {
    final log = PracticeLog(FullStore());
    var changes = 0;
    log.addListener(() => changes++);
    await expectLater(log.add(round([said('tea')])), throwsStateError);
    await expectLater(log.own(TurtleItem.cap), throwsStateError);
    expect(log.rounds, hasLength(1));
    expect(log.wearing, {TurtleItem.cap});
    expect(changes, 2);
  });
}
