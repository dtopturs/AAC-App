import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/models/settings.dart';
import 'package:flutter_application_1/practice/activities.dart';
import 'package:flutter_application_1/practice/postcard_view.dart';
import 'package:flutter_application_1/practice/practice_log.dart';
import 'package:flutter_application_1/practice/practice_views.dart';
import 'package:flutter_application_1/services/vocabulary_format.dart';
import 'package:flutter_application_1/services/word_predictor.dart';
import 'package:flutter_application_1/state/phrases_controller.dart';
import 'package:flutter_application_1/state/settings_controller.dart';
import 'package:flutter_application_1/widgets/aac_grid_button.dart';
import 'package:flutter_application_1/widgets/side_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fakes.dart';
import 'speech_service_test.dart' show sendSpeechEvent;

final _hangul = RegExp('[가-힣]');
final _englishWord = RegExp('[A-Za-z]{2,}');

/// Latin letters that are fine on a Korean screen.
const _allowedInKorean = {'English', 'ARASAAC', 'TV', 'DVD', 'DJ', 'PC', 'OK'};

/// English until practice is translated. The speech bubble, postcards, idea
/// cards and the words listed as practiced are also left out for now.
final _translatedLater = {
  for (final kind in ActivityKind.values) ...[
    kind.title.toLowerCase(),
    kind.detail.toLowerCase(),
  ],
  for (final place in Place.values) place.title.toLowerCase(),
  'a good time together',
};

/// Called each time a screen is showing.
typedef Visit = void Function(String screen, {bool typedText});

void main() {
  final boards = readVocabulary(
    jsonDecode(File('assets/vocab/starter.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  final l = lookupAppLocalizations(const Locale('ko'));

  late SettingsController settings;
  late PhrasesController phrases;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  /// Fails quickly on a screen that never stops moving.
  Future<void> settle(WidgetTester tester) => tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 5),
  );

  Future<void> openApp(
    WidgetTester tester, [
    Size size = const Size(1200, 800),
  ]) async {
    settings = SettingsController();
    phrases = PhrasesController();
    await settings.update(const Settings(language: AppLanguage.korean));
    await settings.load();
    await phrases.load();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async {
        if (call.method == 'speak') {
          unawaited(sendSpeechEvent('speak.onStart'));
          unawaited(sendSpeechEvent('speak.onComplete'));
        }
        return call.method == 'getVoices' ? <Object>[] : 1;
      },
    );
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AACApp(
        store: MemoryBoardStore(),
        starter: boards,
        saved: null,
        settings: settings,
        phrases: phrases,
        predictor: WordPredictor(),
        practice: PracticeLog(),
        alert: FakeAlert(),
      ),
    );
    await settle(tester);
  }

  Finder sideButton(IconData icon) =>
      find.descendant(of: find.byType(SideBar), matching: find.byIcon(icon));
  Finder buttonThat(ButtonAction action) => find.byWidgetPredicate(
    (w) => w is AACGridButton && w.button.action == action,
  );

  /// The buttons of the board while editing.
  Finder editable(ButtonAction action) =>
      find.byWidgetPredicate((w) => w is AACTile && w.button.action == action);

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  /// The device's Back button closes dialogs and screens.
  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await settle(tester);
  }

  // The turtle looks around now and then, so practice never settles.
  Future<void> wait(WidgetTester tester, [int seconds = 1]) async {
    for (var i = 0; i < seconds * 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Future<void> tapInPractice(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await wait(tester);
  }

  ScrollPosition listPosition(WidgetTester tester) => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position;

  Future<void> scrollThrough(
    WidgetTester tester,
    String screen,
    Visit visit, {
    bool typedText = true,
  }) async {
    visit(screen, typedText: typedText);
    // A lazy list only guesses its length, so stop when it no longer moves.
    var before = -1.0;
    while (listPosition(tester).pixels > before + 1) {
      final position = listPosition(tester);
      before = position.pixels;
      position.jumpTo(
        min(
          position.pixels + position.viewportDimension * 0.7,
          position.maxScrollExtent,
        ),
      );
      await settle(tester);
      visit(screen, typedText: typedText);
    }
  }

  Future<void> openSettings(WidgetTester tester) async {
    await tester.longPress(sideButton(Icons.settings_rounded));
    await settle(tester);
  }

  /// Taps the row of the open settings screen that has this icon.
  Future<void> tapSetting(WidgetTester tester, IconData icon) async {
    listPosition(tester).jumpTo(0);
    await settle(tester);
    await tester.scrollUntilVisible(
      find.byIcon(icon),
      150,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tap(tester, find.byIcon(icon));
  }

  Future<void> walk(WidgetTester tester, Visit visit) async {
    await phrases.add([
      const AACButton(id: 'a', label: LocalizedText('I need help')),
    ], group: 'Help');

    // The board.
    visit('home');
    await tap(tester, buttonThat(ButtonAction.openFolder).first);
    visit('folder');
    await tap(tester, sideButton(Icons.home_rounded));
    await tester.tap(sideButton(Icons.settings_rounded));
    await settle(tester);
    visit('side bar, after a quick tap on settings');

    await tap(tester, sideButton(Icons.keyboard_rounded));
    visit('keyboard');

    await tap(tester, sideButton(Icons.search_rounded));
    visit('search');
    await tap(tester, find.widgetWithText(InkWell, 'ㅁ').first);
    visit('search with results');
    for (var i = 0; i < 3; i++) {
      await tap(tester, find.widgetWithText(InkWell, 'ㅠ').first);
    }
    visit('search without results');

    // Phrases.
    await tap(tester, sideButton(Icons.favorite_rounded));
    visit('phrases');
    await tap(tester, find.text(l.editPhrases));
    visit('editing phrases');
    await tap(tester, find.text(phrases.phrases.first.textIn('ko')));
    visit('change phrase dialog');
    await tap(tester, find.widgetWithText(TextButton, l.delete));
    visit('delete phrase dialog');
    await back(tester);
    await tap(tester, find.byIcon(Icons.add_rounded));
    visit('new phrase dialog');
    await back(tester);
    await tap(tester, sideButton(Icons.home_rounded));

    // Settings.
    await openSettings(tester);
    await scrollThrough(tester, 'settings', visit);
    await tapSetting(tester, Icons.lock_outline_rounded);
    visit('choose passcode dialog');
    await back(tester);
    await tapSetting(tester, Icons.info_outline_rounded);
    visit('about dialog');
    await back(tester);
    await back(tester);

    await settings.update(
      settings.value.copyWith(passcode: () => Passcode('1234')),
    );
    await settle(tester);
    await openSettings(tester);
    visit('passcode dialog');
    await tap(tester, find.text(l.passcodeForgot));
    visit('forgotten passcode dialog');
    await back(tester);
    await settings.update(settings.value.copyWith(passcode: () => null));
    await settle(tester);

    // Editing.
    await openSettings(tester);
    await tapSetting(tester, Icons.edit_rounded);
    visit('edit mode');
    await tap(tester, editable(ButtonAction.speak).first);
    await scrollThrough(tester, 'word editor', visit, typedText: false);
    await back(tester);
    await tap(tester, editable(ButtonAction.openFolder).first);
    await scrollThrough(tester, 'folder editor', visit, typedText: false);
    await back(tester);
    await tap(tester, find.byIcon(Icons.grid_view_rounded));
    visit('grid size dialog');
    await back(tester);
    await tap(tester, find.byIcon(Icons.check_rounded));

    // Practice.
    final practice = sideButton(Icons.school_rounded);
    await tapInPractice(tester, practice);
    visit('practice menu');
    await tapInPractice(tester, find.text(ActivityKind.thisOrThat.title));
    visit('practice step');
    for (var i = 0; i < 3; i++) {
      await tapInPractice(tester, find.byType(IdeaCard).first);
      visit('practice answer');
      await wait(tester, 2);
    }
    visit('practice finished');
    await tapInPractice(tester, find.byIcon(Icons.photo_library_rounded));
    visit('postcards');
    await tapInPractice(tester, sideButton(Icons.home_rounded));

    await tapInPractice(tester, practice);
    await tapInPractice(tester, find.text(ActivityKind.wordHunt.title));
    for (var i = 1; i <= 3; i++) {
      await tapInPractice(
        tester,
        find.descendant(
          of: find.byType(PracticeStage),
          matching: find.text(l.practiceHelpMe),
        ),
      );
      visit('word hunt, help $i');
    }
    await tapInPractice(tester, practice);
    visit('practice stopped');
    await tapInPractice(tester, practice);
    await tapInPractice(tester, find.text(ActivityKind.dayOut.title));
    visit('day out');
    await tapInPractice(tester, practice);

    // For the helper.
    await openSettings(tester);
    await tapSetting(tester, Icons.school_rounded);
    await scrollThrough(tester, 'practice progress', visit);
    await tap(tester, find.byType(FloatingActionButton));
    visit('add question dialog');
    await tap(tester, find.byType(FilledButton).last);
    visit('add question dialog, nothing typed');
    await back(tester);
    await back(tester);
    await back(tester);
  }

  /// Every piece of text a person could read on screen now.
  Iterable<String> textsOnScreen(
    WidgetTester tester, {
    required bool typedText,
  }) => [
    for (final text in tester.widgetList<Text>(find.byType(Text)))
      text.data ?? text.textSpan!.toPlainText(),
    for (final text in tester.widgetList<RichText>(find.byType(RichText)))
      text.text.toPlainText(),
    for (final text in tester.widgetList<SelectableText>(
      find.byType(SelectableText),
    ))
      text.data ?? '',
    for (final field in tester.widgetList<TextField>(
      find.byType(TextField),
    )) ...[
      field.decoration?.labelText ?? '',
      field.decoration?.helperText ?? '',
      field.decoration?.hintText ?? '',
      field.decoration?.errorText ?? '',
      // The button editor has a field for the English word.
      if (typedText) field.controller?.text ?? '',
    ],
    for (final tooltip in tester.widgetList<Tooltip>(find.byType(Tooltip)))
      tooltip.message ?? '',
  ];

  bool isEnglish(String text) =>
      !_hangul.hasMatch(text) &&
      !_translatedLater.contains(text.toLowerCase()) &&
      _englishWord
          .allMatches(text)
          .any((word) => !_allowedInKorean.contains(word[0]));

  test('the Korean text file matches the English one', () {
    Map<String, String> read(String language) {
      final file = File('lib/l10n/app_$language.arb').readAsStringSync();
      return {
        for (final MapEntry(:key, :value)
            in (jsonDecode(file) as Map<String, dynamic>).entries)
          if (!key.startsWith('@')) key: value as String,
      };
    }

    Set<String?> placeholders(String text) => {
      for (final match in RegExp(r'\{(\w+)[},]').allMatches(text)) match[1],
    };

    // Only placeholders and punctuation.
    const withoutHangul = {'wordCount', 'sliderValue', 'voiceNumber'};
    final english = read('en');
    final korean = read('ko');
    expect(korean.keys.toSet(), english.keys.toSet());
    for (final MapEntry(:key, :value) in korean.entries) {
      expect(value.trim(), isNotEmpty, reason: key);
      if (!withoutHangul.contains(key)) {
        expect(value, contains(_hangul), reason: key);
      }
      expect(placeholders(value), placeholders(english[key]!), reason: key);
    }
  });

  testWidgets('no screen shows English when the language is Korean', (
    tester,
  ) async {
    await openApp(tester);
    // Each English text, with the first screen it was seen on.
    final english = <String, String>{};
    await walk(tester, (screen, {typedText = true}) {
      tester.takeException(); // Layout is checked by the next test.
      final later = {
        for (final bubble in tester.widgetList<PracticeBubble>(
          find.byType(PracticeBubble),
        ))
          bubble.text,
        for (final type in [IdeaCard, PostcardView, Chip])
          for (final text in tester.widgetList<Text>(
            find.descendant(of: find.byType(type), matching: find.byType(Text)),
          ))
            text.data,
      };
      for (final text in textsOnScreen(tester, typedText: typedText)) {
        // 'wqqq' is what the walk itself types into search.
        if (isEnglish(text) && text != 'wqqq' && !later.contains(text)) {
          english.putIfAbsent(text, () => screen);
        }
      }
    });
    expect([
      for (final MapEntry(:key, :value) in english.entries) '$value: "$key"',
    ], isEmpty);
  });

  for (final size in const [Size(1200, 800), Size(800, 1200), Size(960, 600)]) {
    testWidgets('every Korean screen fits $size', (tester) async {
      await openApp(tester, size);
      final problems = <String>[];
      await walk(tester, (screen, {typedText = true}) {
        final error = tester.takeException();
        if (error != null) {
          problems.add('$screen: ${'$error'.split('\n').first}');
        }
      });
      expect(problems, isEmpty);
    });
  }

  testWidgets('a Korean word can be typed with the keys', (tester) async {
    await openApp(tester);
    await tap(tester, sideButton(Icons.keyboard_rounded));
    Future<void> key(String label) =>
        tap(tester, find.widgetWithText(InkWell, label).first);
    // The double letters go away after one letter.
    await tap(tester, find.byIcon(Icons.keyboard_arrow_up_rounded));
    expect(find.text('ㅃ'), findsOneWidget);
    for (final letter in ['ㅃ', 'ㅏ', 'ㅇ']) {
      await key(letter);
    }
    expect(find.text('ㅃ'), findsNothing);
    expect(find.text('빵'), findsWidgets);
    await key(l.space);
    // The other keys, and back again.
    await key('한/영');
    expect(find.text('q'), findsOneWidget);
    await key('123');
    await key('abc');
    await key('한/영');
    await key('123');
    await key('ㄱㄴㄷ');
    expect(find.text('ㅂ'), findsOneWidget);
  });

  testWidgets('a group shown in Korean keeps its English name when saved', (
    tester,
  ) async {
    await openApp(tester);
    await phrases.add([
      const AACButton(id: 'a', label: LocalizedText('I need help')),
    ], group: 'Help');
    await phrases.add([
      const AACButton(id: 'b', label: LocalizedText('hello')),
    ]);
    await tap(tester, sideButton(Icons.favorite_rounded));
    await tap(tester, find.text(l.editPhrases));
    await tap(tester, find.text(l.groupHelpPhrases));
    await tap(tester, find.text(phrases.phrases.first.textIn('ko')));
    await tester.enterText(find.byType(TextField).first, '물 주세요');
    await settle(tester);
    await tap(tester, find.widgetWithText(FilledButton, l.save));

    final reopened = PhrasesController();
    await reopened.load();
    expect(reopened.groups, ['Help', 'My phrases']);
    expect(reopened.inGroup('Help').single.textIn('ko'), '물 주세요');
  });
}
