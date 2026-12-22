import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/models/settings.dart';
import 'package:flutter_application_1/screens/settings_screen.dart';
import 'package:flutter_application_1/services/sentence.dart';
import 'package:flutter_application_1/services/speech_service.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = MethodChannel('flutter_tts');

/// Pretends the device's speech engine reported something.
Future<void> sendSpeechEvent(String name, [Object? argument = true]) =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          _channel.name,
          _channel.codec.encodeMethodCall(MethodCall(name, argument)),
          (_) {},
        );

void main() {
  late List<String> calls;

  /// Runs [body] with an engine that handles `speak` as [onSpeak] says.
  void withEngine(
    String description, {
    required FutureOr<Object?> Function(int attempt) onSpeak,
    FutureOr<Object?> Function()? onSetLanguage,
    required Future<void> Function(WidgetTester tester, SpeechService speech)
    body,
  }) {
    testWidgets(description, (tester) async {
      calls = [];
      var attempts = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
        call,
      ) async {
        calls.add(call.method);
        return switch (call.method) {
          'speak' => await onSpeak(++attempts),
          'setLanguage' when onSetLanguage != null => await onSetLanguage(),
          'getDefaultEngine' => 'engine',
          _ => 1,
        };
      });
      await body(tester, SpeechService());
    });
  }

  Future<Object?> noReply() => Completer<Object?>().future;
  int start() {
    unawaited(sendSpeechEvent('speak.onStart'));
    return 1;
  }

  /// Lets up to [seconds] pass for [result] to arrive.
  Future<SpeechResult?> wait(
    WidgetTester tester,
    Future<SpeechResult> result,
    int seconds,
  ) async {
    SpeechResult? value;
    unawaited(result.then((r) => value = r));
    for (var i = 0; i < seconds * 10 && value == null; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return value;
  }

  withEngine(
    'sets the English voice before every message',
    onSpeak: (_) => start(),
    body: (tester, speech) async {
      expect(await wait(tester, speech.speak('a'), 1), SpeechResult.spoken);
      expect(await wait(tester, speech.speak('b'), 1), SpeechResult.spoken);
      expect(calls.where((c) => c == 'setLanguage'), hasLength(2));
      expect(calls.indexOf('setLanguage'), lessThan(calls.indexOf('speak')));
      expect(calls, isNot(contains('setEngine')));
    },
  );

  withEngine(
    'restarts a dead engine and says the message again',
    onSpeak: (attempt) => attempt == 1 ? noReply() : start(),
    body: (tester, speech) async {
      expect(await wait(tester, speech.speak('a'), 8), SpeechResult.spoken);
      expect(calls, contains('setEngine'));
    },
  );

  withEngine(
    'an engine that accepts the text but stays silent is a failure',
    onSpeak: (_) => 1,
    body: (tester, speech) async {
      expect(await wait(tester, speech.speak('a'), 12), SpeechResult.failed);
    },
  );

  withEngine(
    'an engine that never becomes ready is a failure, and is not restarted',
    onSetLanguage: noReply,
    onSpeak: (_) => 1,
    body: (tester, speech) async {
      expect(await wait(tester, speech.speak('a'), 6), SpeechResult.failed);
      expect(calls, isNot(contains('setEngine')));
    },
  );

  withEngine(
    'errors from the voice are failures',
    onSpeak: (_) {
      unawaited(sendSpeechEvent('speak.onError', 'network'));
      return 1;
    },
    body: (tester, speech) async {
      expect(await wait(tester, speech.speak('a'), 1), SpeechResult.failed);
    },
  );

  withEngine(
    'a missing English voice still speaks, and is reported',
    onSetLanguage: () => 0,
    onSpeak: (_) => start(),
    body: (tester, speech) async {
      expect(
        await wait(tester, speech.speak('a'), 1),
        SpeechResult.noEnglishVoice,
      );
    },
  );

  withEngine(
    'a newer message or Clear ends the old one without a false alarm',
    onSpeak: (attempt) => attempt == 1 ? 1 : start(),
    body: (tester, speech) async {
      final first = speech.speak('a');
      await tester.pump(const Duration(milliseconds: 100));
      expect(await wait(tester, speech.speak('b'), 1), SpeechResult.spoken);
      expect(await wait(tester, first, 1), SpeechResult.replaced);
      expect(calls, isNot(contains('setEngine')));
    },
  );

  withEngine(
    'a late start from the last word does not count for the next message',
    onSpeak: (attempt) => 1,
    onSetLanguage: () async {
      // The previous word's sound begins while this message is being set up.
      await sendSpeechEvent('speak.onStart');
      return 1;
    },
    body: (tester, speech) async {
      final word = speech.speak('want');
      await tester.pump(const Duration(milliseconds: 50));
      final message = speech.speak('want more');
      await tester.pump(const Duration(milliseconds: 50));
      expect(calls.where((c) => c == 'speak'), hasLength(2));
      unawaited(sendSpeechEvent('speak.onStart'));
      expect(await wait(tester, message, 1), SpeechResult.spoken);
      expect(await wait(tester, word, 6), SpeechResult.replaced);
    },
  );

  withEngine(
    'a word waiting for an engine restart is not said after Clear',
    onSpeak: (_) => 1,
    body: (tester, speech) async {
      final word = speech.speak('want');
      await tester.pump(const Duration(seconds: 3));
      await speech.stop();
      expect(await wait(tester, word, 12), SpeechResult.replaced);
      expect(calls.where((c) => c == 'speak'), hasLength(1));
      expect(calls, isNot(contains('setEngine')));
    },
  );

  testWidgets('uses the chosen voice, speed and pitch', (tester) async {
    final sent = <String, Object?>{};
    final order = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
      call,
    ) async {
      sent[call.method] = call.arguments;
      order.add(call.method);
      return call.method == 'speak' ? start() : 1;
    });
    final speech = SpeechService(
      () => const Settings(
        voice: VoiceChoice('en-us-x-iog-local', 'en-US'),
        speed: 1.2,
        pitch: 0.8,
      ),
    );
    expect(await wait(tester, speech.speak('a'), 1), SpeechResult.spoken);
    expect(sent['setVoice'], {'name': 'en-us-x-iog-local', 'locale': 'en-US'});
    expect((sent['setSpeechRate'], sent['setPitch']), (0.6, 0.8));
    // Setting the language resets the voice, so it has to come first.
    expect(order.indexOf('setLanguage'), lessThan(order.indexOf('setVoice')));
  });

  testWidgets('offers English voices, with online ones last and named', (
    tester,
  ) async {
    Map<String, String> voice(String name, String at, {String net = '0'}) => {
      'name': name,
      'locale': at,
      'network_required': net,
      'features': name == 'missing' ? 'notInstalled' : '',
    };
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _channel,
      (call) async => call.method == 'getVoices'
          ? [
              voice('en-us-x-b-local', 'en-US'),
              voice('en-us-x-a-local', 'en-US'),
              voice('en-us-x-a-network', 'en-US', net: '1'),
              voice('ko-kr-x-a-local', 'ko-KR'),
              voice('en-US-language', 'en-US'),
              voice('other-online', 'en-US', net: '1'),
              voice('missing', 'en-GB'),
              voice('Daniel', 'en-GB'),
            ]
          : 1,
    );
    final voices = await SpeechService().voicesFor(AppLanguage.english);
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(voiceNames(voices, l10n).values, [
      'Daniel (British)',
      'American 1',
      'American 2',
      'American 1 (online, clearer)',
    ]);
  });

  withEngine(
    'a short word is said to its end, and only the newest waits for it',
    onSpeak: (_) => start(),
    body: (tester, speech) async {
      await wait(tester, speech.speak('want'), 1);
      final skipped = speech.speak('more');
      final newest = speech.speak('pizza');
      await tester.pump(const Duration(milliseconds: 300));
      expect(calls.where((c) => c == 'speak'), hasLength(1));
      await sendSpeechEvent('speak.onComplete');
      expect(await wait(tester, newest, 1), SpeechResult.spoken);
      expect(await wait(tester, skipped, 1), SpeechResult.replaced);
      expect(calls.where((c) => c == 'speak'), hasLength(2));
    },
  );

  withEngine(
    'a word whose end is never reported only holds up the next one briefly',
    onSpeak: (_) => start(),
    body: (tester, speech) async {
      await wait(tester, speech.speak('want'), 1);
      expect(await wait(tester, speech.speak('more'), 1), SpeechResult.spoken);
    },
  );

  withEngine(
    'a long message is replaced at once',
    onSpeak: (_) => start(),
    body: (tester, speech) async {
      await wait(tester, speech.speak('I want to go home and sleep now'), 1);
      final stop = speech.speak('stop');
      await tester.pump(const Duration(milliseconds: 50));
      expect(calls.where((c) => c == 'speak'), hasLength(2));
      expect(await wait(tester, stop, 1), SpeechResult.spoken);
    },
  );

  testWidgets('an online voice that fails gives way to one on the device', (
    tester,
  ) async {
    final order = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
      call,
    ) async {
      order.add(call.method);
      if (call.method != 'speak') return 1;
      if (order.contains('setVoice') && order.last == 'speak') {
        final attempts = order.where((c) => c == 'speak').length;
        return attempts == 1 ? 0 : start();
      }
      return 1;
    });
    final speech = SpeechService(
      () => const Settings(voice: VoiceChoice('en-us-x-a-network', 'en-US')),
    );
    expect(await wait(tester, speech.speak('a'), 1), SpeechResult.spoken);
    expect(order.where((c) => c == 'setVoice'), hasLength(1));
    expect(order, isNot(contains('setEngine')));
  });

  group('Korean', () {
    /// Speaks [text] on a device where [hasVoice] says which locales work, and
    /// returns what was sent to it.
    Future<(SpeechResult?, List<(String, Object?)>)> say(
      WidgetTester tester,
      String text, {
      Settings settings = const Settings(language: AppLanguage.korean),
      String? english,
      bool Function(String locale)? isOffered,
      bool Function(String locale)? hasVoice,
    }) async {
      final sent = <(String, Object?)>[];
      var locale = '';
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
        call,
      ) async {
        sent.add((call.method, call.arguments));
        switch (call.method) {
          case 'getDefaultEngine':
            return 'engine';
          case 'setLanguage':
            final wanted = call.arguments as String;
            if (!(isOffered?.call(wanted) ?? true)) return 0;
            locale = wanted;
          case 'speak' when !(hasVoice?.call(locale) ?? true):
            unawaited(sendSpeechEvent('speak.onError', 'not installed'));
          case 'speak':
            return start();
        }
        return 1;
      });
      final result = await wait(
        tester,
        SpeechService(() => settings).speak(text, english: english),
        5,
      );
      return (result, sent);
    }

    Object? last(List<(String, Object?)> sent, String method) =>
        sent.lastWhere((call) => call.$1 == method).$2;

    /// The plugin sends the text alone, or along with other options.
    String said(List<(String, Object?)> sent) => '${last(sent, 'speak')}';

    testWidgets('uses the Korean voice, and the English one for English', (
      tester,
    ) async {
      const settings = Settings(
        language: AppLanguage.korean,
        voice: VoiceChoice('en-voice', 'en-US'),
        koreanVoice: VoiceChoice('ko-voice', 'ko-KR'),
      );
      var (result, sent) = await say(tester, '물 주세요', settings: settings);
      expect(result, SpeechResult.spoken);
      expect(last(sent, 'setLanguage'), 'ko-KR');
      expect(last(sent, 'setVoice'), {'name': 'ko-voice', 'locale': 'ko-KR'});

      (result, sent) = await say(tester, 'pizza', settings: settings);
      expect(last(sent, 'setLanguage'), 'en-US');
      expect(last(sent, 'setVoice'), {'name': 'en-voice', 'locale': 'en-US'});
    });

    testWidgets('says the English word if the device has no Korean', (
      tester,
    ) async {
      final (result, sent) = await say(
        tester,
        '물',
        english: 'water',
        isOffered: (locale) => locale == 'en-US',
      );
      expect(result, SpeechResult.noKoreanVoice);
      expect(said(sent), contains('water'));
      expect(sent.where((call) => call.$1 == 'speak'), hasLength(1));
    });

    testWidgets('says the English word if Korean was never downloaded', (
      tester,
    ) async {
      final (result, sent) = await say(
        tester,
        '물',
        english: 'water',
        hasVoice: (locale) => locale == 'en-US',
      );
      expect(result, SpeechResult.noKoreanVoice);
      expect(said(sent), contains('water'));
      expect(last(sent, 'setLanguage'), 'en-US');
    });

    testWidgets('is a failure if there is nothing else to say', (tester) async {
      final (result, _) = await say(
        tester,
        '물',
        hasVoice: (locale) => locale == 'en-US',
      );
      expect(result, SpeechResult.failed);
    });
  });

  test('the voice fits what is written', () {
    const english = AppLanguage.english;
    const korean = AppLanguage.korean;
    expect(languageOf('물', english), korean);
    expect(languageOf('pizza 먹고 싶어요', english), korean);
    expect(languageOf('water', korean), english);
    expect(languageOf('119', korean), korean);
    expect(languageOf('911', english), english);
  });

  test('Korean messages end the way people say them', () {
    expect(asSentence('물'), '물');
    expect(asSentence('물 주세요'), '물 주세요.');
    expect(asSentence('화장실 어디예요'), '화장실 어디예요?');
    expect(asSentence('뭐예요'), '뭐예요?');
    expect(asSentence('같이 갈까'), '같이 갈까?');
    expect(asSentence('도와줄 수 있습니까'), '도와줄 수 있습니까?');
    // "Because my head hurts" and "I have a fever" are not questions.
    expect(asSentence('머리가 아프니까'), '머리가 아프니까.');
    expect(asSentence('열이 나요'), '열이 나요.');
  });

  test('messages end the way people say them', () {
    expect(asSentence('want'), 'want');
    expect(asSentence('I want pizza'), 'I want pizza.');
    expect(asSentence('where is my phone'), 'where is my phone?');
    expect(asSentence('can you help me'), 'can you help me?');
    expect(asSentence('do it now'), 'do it now.');
    expect(asSentence('Good morning!'), 'Good morning!');
  });
}
