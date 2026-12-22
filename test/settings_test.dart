import 'dart:async';
import 'dart:convert';

import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/models/phrase.dart';
import 'package:flutter_application_1/models/settings.dart';
import 'package:flutter_application_1/practice/practice_rewards.dart';
import 'package:flutter_application_1/state/phrases_controller.dart';
import 'package:flutter_application_1/state/settings_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('every setting survives saving', () {
    const changed = Settings(
      voice: VoiceChoice('v', 'en-GB'),
      speed: 1.1,
      pitch: 0.9,
      speakEachWord: false,
      newMessageAfterSpeaking: true,
      showCoreWords: false,
      animateWords: false,
      barOnRight: false,
      learnWords: false,
      look: AppLook.black,
      bigWords: true,
      showTurtle: false,
      calmPractice: true,
      reward: RewardKind.dressUp,
    );
    final json = jsonEncode(changed.toJson());
    final loaded = Settings.fromJson(jsonDecode(json) as Map<String, dynamic>);
    expect(jsonEncode(loaded.toJson()), json);
    expect(loaded.copyWith(voice: () => null).voice, isNull);
  });

  test('a passcode is remembered without storing its digits', () {
    final saved = jsonEncode(Settings(passcode: Passcode('4821')).toJson());
    expect(saved, isNot(contains('4821')));
    final loaded = Settings.fromJson(jsonDecode(saved) as Map<String, dynamic>);
    expect(loaded.passcode!.matches('4821'), isTrue);
    expect(loaded.passcode!.matches('4822'), isFalse);
    expect(loaded.copyWith(passcode: () => null).passcode, isNull);
  });

  test('missing and impossible values fall back safely', () {
    expect(Settings.fromJson({}).toJson(), const Settings().toJson());
    expect(Settings.fromJson({'speed': 99}).speed, Settings.maxSpeed);
    expect(
      Settings.fromJson({'reward': 'medals'}).reward,
      RewardKind.postcards,
    );
  });

  test('practice starts lively, with the turtle and postcards', () {
    final settings = Settings.fromJson({});
    expect(settings.showTurtle, isTrue);
    expect(settings.calmPractice, isFalse);
    expect(settings.reward, RewardKind.postcards);
  });

  test('the old robotic speed is replaced once, unless it is chosen', () {
    expect(Settings.fromJson({'speed': 0.7}).speed, 1);
    expect(Settings.fromJson({'speed': 0.8}).speed, 0.8);
    final chosen = const Settings(speed: 0.7).toJson();
    expect(Settings.fromJson(chosen).speed, 0.7);
  });

  test(
    'damaged settings and phrases are kept, and the app still opens',
    () async {
      final prefs = SharedPreferencesAsync();
      await prefs.setString('aac_settings', '{broken');
      await prefs.setString('aac_phrases', '{"not": "a list"}');
      final settings = SettingsController();
      final phrases = PhrasesController();
      await settings.load();
      await phrases.load();
      expect(settings.value.toJson(), const Settings().toJson());
      expect(phrases.phrases, isEmpty);
      expect(await prefs.getString('aac_settings_damaged'), '{broken');

      await phrases.add([const AACButton(id: 'a', label: LocalizedText('hi'))]);
      expect(await prefs.getString('aac_phrases_damaged'), '{"not": "a list"}');
    },
  );

  test('starter phrases are offered once, and never come back', () async {
    Phrase phrase(String text, {String group = 'Help'}) =>
        Phrase([AACButton(id: text, label: LocalizedText(text))], group: group);
    final starters = [phrase('I need help'), phrase('thank you')];
    Future<PhrasesController> open() async {
      final phrases = PhrasesController();
      await phrases.load(starters: starters);
      return phrases;
    }

    List<String> texts(PhrasesController phrases) => [
      for (final phrase in phrases.phrases) phrase.textIn('en'),
    ];
    expect(texts(await open()), ['I need help', 'thank you']);

    // Phrases saved before there were starters come first, and only once.
    await SharedPreferencesAsync().setString(
      'aac_phrases',
      jsonEncode([phrase('Thank you', group: Phrase.mainGroup).toJson()]),
    );
    final updated = await open();
    expect(texts(updated), ['Thank you', 'I need help']);
    await updated.remove(updated.phrases.last);
    expect(texts(await open()), ['Thank you']);
  });

  test('the newest of several quick changes is the one kept', () async {
    final settings = SettingsController();
    for (var i = 0; i < 10; i++) {
      unawaited(settings.update(Settings(speed: 0.5 + i / 20)));
    }
    await settings.update(const Settings(speed: 1.3));
    final reopened = SettingsController();
    await reopened.load();
    expect(reopened.value.speed, 1.3);
  });
}
