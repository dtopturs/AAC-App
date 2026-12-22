import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/models/phrase.dart';
import 'package:flutter_application_1/models/settings.dart';
import 'package:flutter_application_1/practice/postcard_view.dart';
import 'package:flutter_application_1/practice/practice_log.dart';
import 'package:flutter_application_1/practice/practice_views.dart';
import 'package:flutter_application_1/practice/scene_view.dart';
import 'package:flutter_application_1/screens/talk_screen.dart';
import 'package:flutter_application_1/services/backup.dart';
import 'package:flutter_application_1/services/media_library.dart';
import 'package:flutter_application_1/services/vocabulary_format.dart';
import 'package:flutter_application_1/services/word_predictor.dart';
import 'package:flutter_application_1/state/phrases_controller.dart';
import 'package:flutter_application_1/state/settings_controller.dart';
import 'package:flutter_application_1/widgets/aac_grid_button.dart';
import 'package:flutter_application_1/widgets/backup_section.dart';
import 'package:flutter_application_1/widgets/highlight.dart';
import 'package:flutter_application_1/widgets/message_bar.dart';
import 'package:flutter_application_1/widgets/notice.dart';
import 'package:flutter_application_1/widgets/side_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fakes.dart';
import 'speech_service_test.dart' show sendSpeechEvent;

void main() {
  final starter = readVocabulary(
    jsonDecode(File('test/fixtures/boards_v1.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  late MemoryBoardStore store;
  late List<MethodCall> speechCalls;
  late SettingsController settings;
  late PhrasesController phrases;
  late FakeAlert alert;
  late PracticeLog practice;
  var speechWorks = true;

  /// Whether the voice reports the end of words at once.
  var wordsEnd = true;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  List<String> spoken() => [
    for (final call in speechCalls)
      if (call.method ==
          'speak') // Android gets a map, other systems just the text.
        // The full stop that voices need is left out here.
        (call.arguments is Map
                ? call.arguments['text'] as String
                : call.arguments as String)
            .replaceFirst(RegExp(r'\.$'), ''),
  ];

  Future<void> openApp(
    WidgetTester tester, {
    Vocabulary? saved,
    Settings? withSettings,
    EarlierVersions? earlier,
  }) async {
    settings = SettingsController();
    phrases = PhrasesController();
    alert = FakeAlert();
    practice = PracticeLog();
    if (withSettings != null) await settings.update(withSettings);
    await settings.load();
    await phrases.load();
    store = MemoryBoardStore()..saved = saved;
    speechCalls = [];
    speechWorks = true;
    wordsEnd = true;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async {
        speechCalls.add(call);
        if (call.method == 'speak') {
          if (!speechWorks) return 0;
          unawaited(sendSpeechEvent('speak.onStart'));
          if (wordsEnd) unawaited(sendSpeechEvent('speak.onComplete'));
        }
        return 1;
      },
    );
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AACApp(
        store: store,
        starter: starter,
        saved: saved,
        settings: settings,
        phrases: phrases,
        predictor: WordPredictor(),
        practice: practice,
        alert: alert,
        earlier: earlier,
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder gridButton(String label) => find.byWidgetPredicate(
    (widget) => widget is AACGridButton && widget.button.label.en == label,
  );
  final gridButtons = find.byType(AACGridButton);

  Finder barButton(String label) => find.descendant(
    of: find.byType(SideBar),
    matching: find.widgetWithText(InkWell, label),
  );
  Future<void> openSettings(WidgetTester tester) async {
    await tester.longPress(barButton('Settings'));
    await tester.pumpAndSettle();
  }

  Future<void> tapSetting(WidgetTester tester, Finder setting) async {
    await tester.scrollUntilVisible(
      setting,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(setting);
    await tester.pumpAndSettle();
  }

  Future<void> startEditing(WidgetTester tester) async {
    await openSettings(tester);
    await tapSetting(tester, find.text('Edit boards'));
  }

  Future<void> openGridSize(WidgetTester tester) async {
    await startEditing(tester);
    await tester.tap(find.text('Grid size'));
    await tester.pumpAndSettle();
  }

  Future<void> closeSettings(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  testWidgets('tapping words builds a message that can be spoken and cleared', (
    tester,
  ) async {
    await openApp(tester);
    // No waiting between taps: the flying picture must not block the second.
    await tester.tap(gridButton('want'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(gridButton('more'));
    await tester.pumpAndSettle();

    final inMessage = find.descendant(
      of: find.byType(MessageBar),
      matching: find.byType(AACTile),
    );
    expect(inMessage, findsNWidgets(2));

    await tester.tap(find.text('Speak'));
    await tester.pumpAndSettle();
    expect(spoken(), ['want', 'more', 'want more']);

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(inMessage, findsNothing);
  });

  testWidgets('the device Back button leaves a folder, not the app', (
    tester,
  ) async {
    var closed = false;
    await openApp(tester);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') closed = true;
        return null;
      },
    );
    await tester.tap(gridButton('want'));
    await tester.tap(gridButton('off'));
    await tester.pumpAndSettle();
    expect(find.text('FUTBOL'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(closed, isFalse);
    expect(find.widgetWithText(MessageBar, 'want'), findsOneWidget);
  });

  testWidgets('the newest word stays visible in a long message', (
    tester,
  ) async {
    await openApp(tester);
    for (var i = 0; i < 20; i++) {
      await tester.tap(gridButton('want'));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.tap(gridButton('more'));
    await tester.pumpAndSettle();
    final newest = find.descendant(
      of: find.byType(MessageBar),
      matching: find.text('more'),
    );
    expect(newest.hitTestable(), findsOneWidget);
  });

  for (final size in const [Size(1280, 800), Size(960, 600), Size(800, 360)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('fits a $size screen with text at $scale', (tester) async {
        await openApp(
          tester,
          saved: starter.withPage(starter.homePage.copyWith(rows: 8)),
        );
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.pumpAndSettle();
        await tester.tap(gridButton('want'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('the picture credits can be read', (tester) async {
    await openApp(tester);
    await openSettings(tester);
    await tapSetting(tester, find.text('About this app'));
    expect(find.textContaining('Sergio Palao for ARASAAC'), findsOneWidget);
  });

  testWidgets('words can be taken back one at a time', (tester) async {
    await openApp(tester);
    await tester.tap(gridButton('want'));
    await tester.tap(gridButton('more'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo word'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(MessageBar, 'want'), findsOneWidget);
    expect(find.widgetWithText(MessageBar, 'more'), findsNothing);
  });

  testWidgets('words are only said one by one if that is turned on', (
    tester,
  ) async {
    await openApp(tester, withSettings: const Settings(speakEachWord: false));
    await tester.tap(gridButton('want'));
    await tester.pumpAndSettle();
    expect(spoken(), isEmpty);
  });

  testWidgets('a spoken message can make way for the next one', (tester) async {
    await openApp(
      tester,
      withSettings: const Settings(
        newMessageAfterSpeaking: true,
        speakEachWord: false,
      ),
    );
    await tester.tap(gridButton('want'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speak'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(MessageBar, 'want'), findsOneWidget);
    await tester.tap(gridButton('help'));
    await tester.tap(gridButton('more'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(MessageBar, 'want'), findsNothing);
    expect(find.widgetWithText(MessageBar, 'help'), findsOneWidget);
    expect(find.widgetWithText(MessageBar, 'more'), findsOneWidget);
  });

  testWidgets('a phrase can be saved, spoken and deleted', (tester) async {
    await openApp(tester, withSettings: const Settings(speakEachWord: false));
    await tester.tap(gridButton('want'));
    await tester.tap(gridButton('more'));
    await tester.pumpAndSettle();
    await tester.tap(barButton('Phrases'));
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Save this message');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(save).onPressed, isNull);

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('want more'));
    await tester.pumpAndSettle();
    expect(spoken(), ['want more']);
    expect(find.widgetWithText(MessageBar, 'more'), findsOneWidget);

    final reopened = PhrasesController();
    await reopened.load();
    expect(reopened.phrases.single.textIn('en'), 'want more');

    Future<void> askToDelete() async {
      await tester.tap(find.text('want more'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Edit phrases'));
    await tester.pumpAndSettle();
    await askToDelete();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(phrases.phrases, hasLength(1));
    await askToDelete();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(phrases.phrases, isEmpty);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(gridButtons, findsNWidgets(60));
  });

  testWidgets('phrases can be written, changed, grouped and put in order', (
    tester,
  ) async {
    await openApp(tester);
    Finder field(String label) => find.widgetWithText(TextField, label);
    List<String> shown() => [
      for (final phrase in phrases.phrases) phrase.textIn('en'),
    ];
    await phrases.add([
      const AACButton(id: 'x', label: LocalizedText('hi'), audioFile: 'hi.m4a'),
    ]);
    await tester.tap(barButton('Phrases'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit phrases'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New phrase'));
    await tester.pumpAndSettle();
    await tester.enterText(field('What it says'), 'I want sushi!');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Listen'));
    await tester.pumpAndSettle();
    expect(spoken(), ['I want sushi!']);
    await tester.enterText(field('Group'), 'Restaurant');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(shown(), ['hi', 'I want sushi!']);
    // Words on the boards bring their pictures.
    expect(phrases.phrases.last.buttons.map((b) => b.label.en), [
      'I',
      'want',
      'sushi!',
    ]);
    expect(phrases.phrases.last.buttons[1].picture, isNotNull);

    await tester.tap(find.byTooltip('Move later').first);
    await tester.pumpAndSettle();
    expect(shown(), ['I want sushi!', 'hi']);

    // Changing only the group keeps the recording.
    await tester.tap(find.text('hi'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Group'), 'Greetings');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(phrases.phrases.last.buttons.single.audioFile, 'hi.m4a');

    await tester.tap(find.text('Done'));
    await tester.tap(find.text('Restaurant'));
    await tester.pumpAndSettle();
    expect(find.text('hi'), findsNothing);
    expect(find.text('I want sushi!'), findsOneWidget);

    final reopened = PhrasesController();
    await reopened.load();
    expect(reopened.groups, ['Restaurant', 'Greetings']);
  });

  testWidgets('tapping the message says it', (tester) async {
    await openApp(tester, withSettings: const Settings(speakEachWord: false));
    await tester.tap(gridButton('want'));
    await tester.tap(gridButton('more'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(MessageBar), matching: find.text('more')),
    );
    await tester.pumpAndSettle();
    expect(spoken(), ['want more']);
  });

  testWidgets('a message that could not be spoken is not replaced', (
    tester,
  ) async {
    await openApp(
      tester,
      withSettings: const Settings(
        newMessageAfterSpeaking: true,
        speakEachWord: false,
      ),
    );
    speechWorks = false;
    await tester.tap(gridButton('want'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speak'));
    await tester.pumpAndSettle();
    expect(find.textContaining('could not be spoken'), findsOneWidget);
    await tester.tap(gridButton('more'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(MessageBar, 'want'), findsOneWidget);
  });

  testWidgets('notices go away, and never block the buttons under them', (
    tester,
  ) async {
    await openApp(tester);
    await tester.tap(barButton('Settings'));
    await tester.pumpAndSettle();
    final notice = find.text('Press and hold to open settings.');
    expect(notice, findsOneWidget);
    // The notice overlaps the top of the first row.
    final help = tester.getRect(gridButton('help'));
    final covered = Offset(help.center.dx, help.top + 4);
    expect(tester.getRect(find.byType(NoticeArea)).contains(covered), isTrue);
    await tester.tapAt(covered);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(MessageBar, 'help'), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
    expect(notice, findsNothing);
  });

  testWidgets('the alert can be started and stopped, and warns if broken', (
    tester,
  ) async {
    await openApp(tester);
    await tester.tap(barButton('Alert'));
    await tester.pumpAndSettle();
    expect(alert.playing.value, isTrue);
    await tester.tap(barButton('Stop'));
    await tester.pumpAndSettle();
    expect(alert.playing.value, isFalse);

    alert.works = false;
    await tester.tap(barButton('Alert'));
    await tester.pumpAndSettle();
    expect(find.textContaining('alert sound could not'), findsOneWidget);
  });

  testWidgets('a button can be given a Korean word, which is shown and said', (
    tester,
  ) async {
    final l10n = lookupAppLocalizations(const Locale('ko'));
    await openApp(tester);
    await openSettings(tester);
    await tapSetting(tester, find.text('한국어'));
    expect(settings.value.language, AppLanguage.korean);

    await tapSetting(tester, find.text(l10n.editBoards));
    await tester.tap(find.text('want'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, l10n.wordInKorean),
      '주세요',
    );
    await tester.tap(find.text(l10n.save));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.done));
    await tester.pumpAndSettle();

    expect(find.text('주세요'), findsOneWidget);
    expect(find.text('want'), findsNothing);
    speechCalls.clear();
    await tester.tap(gridButton('want'));
    await tester.pumpAndSettle();
    expect(spoken(), ['주세요']);
    expect(
      speechCalls.lastWhere((c) => c.method == 'setLanguage').arguments,
      'ko-KR',
    );

    // Going back to English keeps the Korean word for next time.
    await settings.update(const Settings());
    await tester.pumpAndSettle();
    expect(find.text('want'), findsWidgets);
    expect(find.text('주세요'), findsNothing);
  });

  testWidgets('a phrase can be changed in Korean', (tester) async {
    final l10n = lookupAppLocalizations(const Locale('ko'));
    await openApp(
      tester,
      withSettings: const Settings(language: AppLanguage.korean),
    );
    await phrases.add([
      for (final word in ['I', 'need', 'help'])
        AACButton(id: word, label: LocalizedText(word)),
    ], group: 'Help');
    await tester.tap(barButton(l10n.phrases));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.editPhrases));
    await tester.pumpAndSettle();
    await tester.tap(find.text('도와주세요'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, l10n.whatItSays),
      '빨리 도와주세요',
    );
    await tester.tap(find.text(l10n.save));
    await tester.pumpAndSettle();
    expect(phrases.phrases.single.textIn('ko'), '빨리 도와주세요');
    expect(phrases.phrases.single.group, 'Help');
  });

  testWidgets('settings apply at once and are remembered', (tester) async {
    await openApp(tester);
    final before = tester.getRect(find.byType(SideBar)).left;
    await openSettings(tester);
    await tapSetting(tester, find.text('Put the side bar on the right'));
    await closeSettings(tester);
    expect(tester.getRect(find.byType(SideBar)).left, lessThan(before));

    final reopened = SettingsController();
    await reopened.load();
    expect(reopened.value.barOnRight, isFalse);
  });

  testWidgets('the message and folder survive moving the side bar', (
    tester,
  ) async {
    await openApp(tester);
    await tester.tap(gridButton('want'));
    await tester.tap(gridButton('off'));
    await tester.pumpAndSettle();
    await settings.update(const Settings(barOnRight: false));
    await tester.pumpAndSettle();
    expect(find.text('FUTBOL'), findsOneWidget);
    expect(find.widgetWithText(MessageBar, 'want'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hidden buttons leave a gap', (tester) async {
    await openApp(tester);
    final before = tester.getRect(gridButton('who'));

    final home = starter.homePage;
    final yes = home.buttonAt(0, 0)!.copyWith(hidden: true);
    await tester.pumpWidget(const SizedBox());
    await openApp(
      tester,
      saved: starter.withPage(
        home.copyWith(buttons: {...home.buttons, yes.id: yes}),
      ),
    );
    expect(gridButton('yes'), findsNothing);
    expect(tester.getRect(gridButton('who')), before);
  });

  testWidgets('resizing one page is saved and leaves others alone', (
    tester,
  ) async {
    await openApp(tester);
    expect(gridButtons, findsNWidgets(60));

    await openGridSize(tester);
    final saveButton = tester.getRect(find.text('Save'));
    await tester.tap(find.byTooltip('Fewer rows'));
    await tester.pump();
    expect(tester.getRect(find.text('Save')), saveButton);
    expect(find.textContaining('10 buttons will be hidden'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(gridButtons, findsNWidgets(50));

    final saved = store.saved!;
    expect(saved.homePage.rows, 5);
    expect(saved.pages['amazing_board']!.rows, 6);
    expect(saved.homePage.buttonAt(5, 9)?.label.en, 'on');
  });

  testWidgets('a change that cannot be saved is reported', (tester) async {
    await openApp(tester);
    store.failing = true;
    await openGridSize(tester);
    await tester.tap(find.byTooltip('Fewer rows'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('could not be saved'), findsOneWidget);
  });

  testWidgets('a folder can be left when its Back button is hidden', (
    tester,
  ) async {
    final folder = starter.pages['futbol_board']!;
    await openApp(
      tester,
      saved: starter.withPage(folder.copyWith(rows: 2, columns: 2)),
    );
    expect(tester.widget<InkWell>(barButton('Back')).onTap, isNull);

    await tester.tap(gridButton('off'));
    await tester.pumpAndSettle();
    expect(find.text('FUTBOL'), findsOneWidget);
    expect(gridButton('Back'), findsNothing);

    await tester.tap(barButton('Back'));
    await tester.pumpAndSettle();
    expect(gridButtons, findsNWidgets(60));
  });

  Finder field(String label) => find.widgetWithText(TextField, label);

  testWidgets('a new word can be added, used, changed and taken back', (
    tester,
  ) async {
    await openApp(
      tester,
      saved: starter.withPage(starter.homePage.copyWith(rows: 7)),
      withSettings: const Settings(speakEachWord: false),
    );
    await startEditing(tester);
    await tester.tap(find.bySemanticsLabel('Empty, row 7, column 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('This is needed'), findsOneWidget);

    await tester.enterText(field('Word or phrase'), 'Break');
    await tester.enterText(
      field('Say something different in English (optional)'),
      'I need a break.',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await tester.tap(gridButton('Break'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speak'));
    await tester.pumpAndSettle();
    expect(spoken(), ['I need a break']);
    expect(store.saved!.homePage.buttonAt(6, 0)!.label.en, 'Break');

    await startEditing(tester);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.saved!.homePage.buttonAt(6, 0), isNull);
  });

  testWidgets('a new folder opens, and can be deleted', (tester) async {
    await openApp(
      tester,
      saved: starter.withPage(starter.homePage.copyWith(rows: 7)),
    );
    await startEditing(tester);
    await tester.tap(find.bySemanticsLabel('Empty, row 7, column 3'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Folder'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Folder name'), 'Church');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(gridButton('Church'));
    await tester.pumpAndSettle();
    expect(find.text('CHURCH'), findsOneWidget);
    expect(store.saved!.pages, hasLength(starter.pages.length + 1));

    await tester.tap(barButton('Home'));
    await startEditing(tester);
    await tester.tap(find.text('CHURCH'));
    await tester.pumpAndSettle();
    final delete = find.text('Delete');
    await tester.scrollUntilVisible(
      delete,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(store.saved!.pages, hasLength(starter.pages.length));
  });

  testWidgets('new folders start empty, as big as the page they are on', (
    tester,
  ) async {
    await openApp(
      tester,
      saved: starter.withPage(
        starter.homePage.copyWith(rows: 2, columns: 7, slots: [], buttons: {}),
      ),
    );
    Future<void> addFolder(String name) async {
      await tester.tap(find.bySemanticsLabel('Empty, row 1, column 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Folder'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Folder name'), name);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
    }

    await startEditing(tester);
    await addFolder('Church');
    await tester.tap(find.text('CHURCH'));
    await tester.pumpAndSettle();
    final open = find.text('Open to edit inside');
    await tester.scrollUntilVisible(
      open,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(open);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('^Empty, row')), findsNWidgets(14));
    await addFolder('Songs');
    final whileEditing = tester.getRect(find.text('SONGS'));

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(gridButtons, findsOneWidget);
    expect(tester.getRect(find.text('SONGS')), whileEditing);

    await tester.tap(barButton('Home'));
    await tester.pumpAndSettle();
    await tester.tap(gridButton('Church'));
    await tester.pumpAndSettle();
    await tester.tap(gridButton('Songs'));
    await tester.pumpAndSettle();
    expect(find.text('SONGS'), findsOneWidget);
    expect(gridButtons, findsNothing);
    for (final page in store.saved!.pages.values) {
      if (page.id.startsWith('page-')) {
        expect((page.rows, page.columns), (2, 7));
      }
    }
  });

  testWidgets('changes in a folder that does not fit are not lost silently', (
    tester,
  ) async {
    final home = starter.homePage;
    final folder = home.buttons.values.firstWhere((b) => b.label.en == 'off');
    await openApp(tester);
    await tester.tap(gridButton('off'));
    await tester.pumpAndSettle();
    await startEditing(tester);
    // Leaves the folder's own button outside the home page's grid.
    await tester.tap(find.text('Grid size'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Fewer rows'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(barButton('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grid size'));
    await tester.pumpAndSettle();
    while (find
        .textContaining("You won't be able to open")
        .evaluate()
        .isEmpty) {
      await tester.tap(find.byTooltip('Fewer rows'));
      await tester.pump();
    }
    expect(find.textContaining(folder.label.en), findsWidgets);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pump();
    expect(find.textContaining('Your changes are saved, but'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets('holding and dragging swaps two buttons', (tester) async {
    await openApp(tester);
    await startEditing(tester);
    final from = tester.getCenter(find.text('yes'));
    final to = tester.getCenter(find.text('help'));
    final finger = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 400));
    await finger.moveTo(Offset.lerp(from, to, 0.5)!);
    await tester.pump();
    await finger.moveTo(to);
    await tester.pump();
    await finger.up();
    await tester.pumpAndSettle();
    expect(store.saved!.homePage.buttonAt(0, 4)!.label.en, 'yes');
    expect(store.saved!.homePage.buttonAt(0, 0)!.label.en, 'help');
  });

  testWidgets('tapping a button while editing changes it and says nothing', (
    tester,
  ) async {
    await openApp(tester);
    await startEditing(tester);
    await tester.tap(find.text('want'));
    await tester.pumpAndSettle();
    expect(find.text('Change button'), findsOneWidget);
    expect(spoken(), isEmpty);

    // Leaving with changes asks first.
    await tester.enterText(field('Word or phrase'), 'would like');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Change button'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      store.saved!.homePage.buttons.values.any(
        (button) => button.label.en == 'would like',
      ),
      isTrue,
    );
  });

  testWidgets('a passcode guards settings, and can be recovered', (
    tester,
  ) async {
    await openApp(tester, withSettings: Settings(passcode: Passcode('1234')));
    await openSettings(tester);
    expect(find.text('Edit boards'), findsNothing);
    await tester.enterText(find.byType(TextField), '9999');
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Not right'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '1234');
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Edit boards'), findsOneWidget);
    await closeSettings(tester);

    await openSettings(tester);
    await tester.tap(find.text('Forgot it?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Open settings');
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Passcode is on'), findsOneWidget);
    await tester.tap(find.text('Turn off'));
    await tester.pumpAndSettle();
    expect(settings.value.passcode, isNull);
  });

  Future<void> typeKeys(WidgetTester tester, String text) async {
    for (final letter in text.split('')) {
      await tester.tap(find.bySemanticsLabel(letter == ' ' ? 'space' : letter));
      await tester.pump();
    }
  }

  testWidgets('a message can be typed, and typed words get their picture', (
    tester,
  ) async {
    await openApp(tester, withSettings: const Settings(speakEachWord: false));
    await tester.tap(barButton('Keyboard'));
    await tester.pumpAndSettle();
    await typeKeys(tester, 'help sam');
    await tester.tap(find.text('Speak'));
    await tester.pumpAndSettle();
    expect(spoken(), ['help sam']);
    final words = tester
        .widgetList<AACTile>(
          find.descendant(
            of: find.byType(MessageBar),
            matching: find.byType(AACTile),
          ),
        )
        .map((tile) => tile.button)
        .toList();
    expect(words.first.picture, isNotNull);
    expect(words.last.picture, isNull);
  });

  testWidgets('a suggestion replaces the letters typed so far', (tester) async {
    await openApp(tester, withSettings: const Settings(speakEachWord: false));
    await tester.tap(barButton('Keyboard'));
    await tester.pumpAndSettle();
    await typeKeys(tester, 'wan');
    await tester.tap(gridButton('want'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speak'));
    await tester.pumpAndSettle();
    expect(spoken(), ['want']);
  });

  testWidgets('search shows the way to a word, step by step', (tester) async {
    await openApp(tester);
    await tester.tap(gridButton('off'));
    await tester.pumpAndSettle();
    await tester.tap(barButton('Search'));
    await tester.pumpAndSettle();
    await typeKeys(tester, 'amaz');
    await tester.tap(gridButton('amazing').first);
    await tester.pumpAndSettle();

    String ringed() => tester
        .widget<AACGridButton>(
          find.descendant(
            of: find.byWidgetPredicate((w) => w is Highlight && w.on),
            matching: find.byType(AACGridButton),
          ),
        )
        .button
        .label
        .en;
    expect(find.textContaining('FINDING'), findsOneWidget);
    expect(ringed(), 'off');
    // Going the wrong way points back through Home.
    await tester.tap(find.byKey(const ValueKey('home/59')));
    await tester.pumpAndSettle();
    expect(
      find.ancestor(
        of: barButton('Home'),
        matching: find.byWidgetPredicate((w) => w is Highlight && w.on),
      ),
      findsOneWidget,
    );
    await tester.tap(barButton('Home'));
    await tester.pumpAndSettle();
    await tester.tap(gridButton('off'));
    await tester.pumpAndSettle();
    expect(ringed(), 'amazing');
    await tester.tap(gridButton('amazing'));
    await tester.pumpAndSettle();
    expect(find.textContaining('FINDING'), findsNothing);
    expect(find.widgetWithText(MessageBar, 'amazing'), findsOneWidget);
  });

  /// Practice needs the words that come with the app.
  final full = readVocabulary(
    jsonDecode(File('assets/vocab/starter.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  /// Opens the menu and starts one of the ways to practice.
  Future<void> startPractice(
    WidgetTester tester, [
    String kind = 'Play',
  ]) async {
    await tester.tap(barButton('Practice'));
    await tester.pump(const Duration(seconds: 1));
    await tester.ensureVisible(find.text(kind));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(kind));
    await tester.pump(const Duration(seconds: 1));
  }

  final ideas = find.byType(IdeaCard);
  final stage = find.byType(PracticeStage);
  Finder practiceButton(String label) =>
      find.descendant(of: stage, matching: find.text(label));
  final ringed = find.descendant(
    of: find.byWidgetPredicate((w) => w is Highlight && w.on),
    matching: find.byType(AACGridButton),
  );

  // The turtle looks around now and then, so these screens never settle.
  Future<void> wait(WidgetTester tester, [int seconds = 1]) async {
    for (var i = 0; i < seconds * 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  testWidgets('a round of this or that goes on by itself to a postcard', (
    tester,
  ) async {
    await openApp(tester, saved: full);
    await tester.tap(gridButton('more'));
    await tester.pumpAndSettle();
    await startPractice(tester, 'This or that');
    expect(find.widgetWithText(MessageBar, 'more'), findsNothing);
    for (var i = 1; i <= 3; i++) {
      expect(ideas, findsNWidgets(2));
      final idea = tester.widget<IdeaCard>(ideas.first).idea;
      expect(spoken().last.toLowerCase(), startsWith(idea));
      await tester.tap(ideas.first);
      await wait(tester);
      expect(spoken()[spoken().length - 2], idea);
      expect(spoken().last.toLowerCase(), startsWith('$idea!'));
      await wait(tester, 2);
    }
    expect(find.byType(PostcardView), findsOneWidget);
    expect(practice.postcards.single.words, hasLength(3));
    expect(practice.rounds.single.onTheirOwn, 3);

    await tester.tap(find.text('Back to talking'));
    await wait(tester);
    // What was being said before is back.
    expect(find.widgetWithText(MessageBar, 'more'), findsOneWidget);
    expect(stage, findsNothing);
  });

  testWidgets('a trip can be answered with the whole board', (tester) async {
    await openApp(
      tester,
      saved: full,
      withSettings: const Settings(speakEachWord: false),
    );
    await startPractice(tester, 'Day out');
    expect(find.byType(SceneView), findsOneWidget);
    expect(ideas, findsNWidgets(3));
    await tester.tap(find.text('Other words'));
    await wait(tester);
    expect(find.byType(SceneView), findsNothing);
    // Something that has nothing to do with it is welcome too.
    await tester.tap(gridButton('want'));
    await tester.tap(find.text('Speak'));
    await wait(tester);
    expect(spoken().last, contains('want'));
    expect(find.byType(SceneView), findsOneWidget);
    await tester.tap(practiceButton('Next'));
    await wait(tester);
    expect(practiceButton('Skip'), findsOneWidget);
  });

  testWidgets('help shows a picture, then the way, then says it together', (
    tester,
  ) async {
    await openApp(
      tester,
      saved: full,
      withSettings: const Settings(speakEachWord: false),
    );
    await startPractice(tester, 'Word hunt');
    expect(ideas, findsNothing);
    await tester.tap(practiceButton('Help me'));
    await wait(tester);
    expect(ideas, findsWidgets);
    expect(ringed, findsNothing);
    await tester.tap(practiceButton('Help me'));
    await wait(tester);
    expect(spoken().last, 'Follow the ring');
    expect(ringed, findsOneWidget);
    await tester.tap(practiceButton('Help me'));
    await wait(tester);
    expect(practiceButton('Next'), findsOneWidget);
  });

  testWidgets('the ring leads to the word, also on a small screen', (
    tester,
  ) async {
    await openApp(
      tester,
      saved: full.withPage(full.homePage.copyWith(rows: 8)),
    );
    tester.view.physicalSize = const Size(800, 360);
    await tester.pumpAndSettle();
    await startPractice(tester, 'Word hunt');
    await tester.tap(practiceButton('Help me'));
    await wait(tester);
    await tester.tap(practiceButton('Help me'));
    await wait(tester);
    for (var i = 0; i < 4 && ringed.evaluate().isNotEmpty; i++) {
      expect(ringed.hitTestable(), findsOneWidget);
      await tester.tap(ringed);
      await wait(tester);
    }
    expect(practiceButton('Next'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('someone who stays quiet is offered ideas, once', (tester) async {
    await openApp(tester, saved: full);
    await startPractice(tester, 'Make it');
    expect(ideas, findsNothing);
    final before = spoken().length;
    await wait(tester, 14);
    expect(ideas, findsWidgets);
    expect(spoken(), hasLength(before));
  });

  testWidgets('calm practice waits for Next', (tester) async {
    await openApp(
      tester,
      saved: full,
      withSettings: const Settings(calmPractice: true),
    );
    await startPractice(tester, 'This or that');
    await tester.tap(ideas.first);
    await wait(tester, 10);
    expect(practiceButton('Next'), findsOneWidget);
    await tester.tap(practiceButton('Next'));
    await wait(tester);
    expect(practiceButton('Skip'), findsOneWidget);
  });

  testWidgets('a helper adds a question, and any answer is fine', (
    tester,
  ) async {
    await openApp(
      tester,
      saved: full,
      withSettings: const Settings(speakEachWord: false),
    );
    await openSettings(tester);
    await tapSetting(tester, find.text('Progress and your own questions'));
    await tester.tap(find.text('Add a question'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Question or situation'), 'Lunch is ready.');
    final answers = field('Ideas to show, separated by commas (optional)');
    await tester.enterText(answers, 'blorp');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.textContaining('not on the boards'), findsOneWidget);
    await tester.enterText(answers, 'all done, want more');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(practice.ownPrompts.single.answers, [
      ['all done'],
      ['want', 'more'],
    ]);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await startPractice(tester, 'Your questions');
    expect(spoken().last, 'Lunch is ready');
    await tester.tap(gridButton('help'));
    await tester.tap(find.text('Speak'));
    await wait(tester);
    expect(spoken().last, 'Thank you for telling me');
  });

  testWidgets('practice can be left at any time, also by saying stop', (
    tester,
  ) async {
    await openApp(
      tester,
      saved: full,
      withSettings: const Settings(speakEachWord: false),
    );
    await startPractice(tester, 'Make it');
    await tester.tap(barButton('Practice'));
    await wait(tester);
    expect(stage, findsNothing);
    expect(gridButtons, findsWidgets);

    await startPractice(tester, 'Make it');
    await tester.tap(gridButton('stop'));
    await wait(tester);
    await tester.tap(find.text('Speak'));
    await wait(tester);
    expect(stage, findsNothing);
    // It is heard to its end.
    final lastSpeak = speechCalls.lastIndexWhere((c) => c.method == 'speak');
    final lastStop = speechCalls.lastIndexWhere((c) => c.method == 'stop');
    expect(spoken().last, contains('stop'));
    expect(lastStop, lessThan(lastSpeak));
  });

  testWidgets('the turtle never talks over the person', (tester) async {
    await openApp(tester, saved: full);
    await startPractice(tester, 'This or that');
    await tester.tap(find.text('Other words'));
    await wait(tester);
    wordsEnd = false;
    await tester.tap(gridButton('no'));
    await tester.pump(const Duration(milliseconds: 200));
    // Before the reply starts, they say something else.
    await tester.tap(find.text('Clear'));
    await tester.pump(const Duration(milliseconds: 100));
    final before = spoken().length;
    await wait(tester, 2);
    expect(spoken(), hasLength(before));
  });

  testWidgets('a new question never replaces what someone is saying', (
    tester,
  ) async {
    await openApp(tester, saved: full);
    await startPractice(tester, 'This or that');
    await tester.tap(ideas.first);
    await wait(tester);
    // They have more to say about it, on the keyboard.
    await tester.tap(barButton('Keyboard'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(InkWell, 't').first);
    await wait(tester, 10);
    expect(practiceButton('Next'), findsOneWidget);
    expect(find.widgetWithText(MessageBar, 't'), findsOneWidget);
    await tester.tap(practiceButton('Next'));
    await wait(tester);
    expect(practiceButton('Skip'), findsOneWidget);
  });

  testWidgets('pressing Speak after an answer still goes on', (tester) async {
    await openApp(tester, saved: full);
    await startPractice(tester, 'This or that');
    await tester.tap(ideas.first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Speak'));
    await wait(tester, 3);
    expect(practiceButton('Skip'), findsOneWidget);
  });

  testWidgets('pressing Next twice does not skip a question', (tester) async {
    await openApp(tester, saved: full);
    await startPractice(tester, 'This or that');
    await tester.tap(practiceButton('Skip'));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(practiceButton('Skip'));
    await wait(tester);
    expect(find.bySemanticsLabel('Step 2 of 3'), findsOneWidget);
  });

  testWidgets('practice goes on when speech does not work', (tester) async {
    await openApp(tester, saved: full);
    await startPractice(tester, 'This or that');
    speechWorks = false;
    await tester.tap(ideas.first);
    await wait(tester, 6);
    expect(practiceButton('Skip'), findsOneWidget);
    expect(practice.rounds, isEmpty);
  });

  testWidgets('the earlier message comes back however practice is left', (
    tester,
  ) async {
    for (final way in ['Home', 'Keyboard', 'Practice', 'Back']) {
      await tester.pumpWidget(const SizedBox());
      await openApp(tester, saved: full);
      await tester.tap(gridButton('more'));
      await startPractice(tester);
      for (var i = 0; i < 3; i++) {
        await tester.tap(practiceButton('Skip'));
        await wait(tester);
      }
      expect(find.text('Back to talking'), findsOneWidget);
      // There is no blank postcard for saying nothing.
      expect(practice.postcards, isEmpty);
      await tester.tap(barButton(way));
      await wait(tester);
      expect(
        find.widgetWithText(MessageBar, 'more'),
        findsOneWidget,
        reason: way,
      );
    }
  });

  testWidgets('practice fits every screen, with large text too', (
    tester,
  ) async {
    await openApp(tester, saved: full);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final showTurtle in [true, false]) {
      await settings.update(Settings(showTurtle: showTurtle));
      for (final (size, scale) in const [
        (Size(1280, 800), 1.0),
        (Size(960, 600), 2.0),
        (Size(800, 360), 2.0),
        (Size(600, 960), 1.0),
      ]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        tester.view.physicalSize = size;
        await wait(tester);
        for (final kind in [
          'This or that',
          'Day out',
          'Word hunt',
          'Make it',
        ]) {
          await startPractice(tester, kind);
          expect(tester.takeException(), isNull, reason: '$kind at $size');
          for (var i = 0; i < 3; i++) {
            await tester.tap(practiceButton('Help me'));
            await wait(tester);
            expect(tester.takeException(), isNull, reason: '$kind at $size');
            await tester.tap(practiceButton('Skip'));
            await wait(tester);
          }
          expect(tester.takeException(), isNull, reason: 'end at $size');
          await tester.tap(find.text('Back to talking'));
          await wait(tester);
        }
      }
    }
  });

  testWidgets('Speak works even before the screen shows the first word', (
    tester,
  ) async {
    await openApp(tester, withSettings: const Settings(speakEachWord: false));
    final speak = find.text('Speak');
    await tester.tap(speak);
    await tester.pumpAndSettle();
    expect(spoken(), isEmpty);
    // No frame is drawn between these two taps, as on a slow device.
    await tester.tap(gridButton('help'));
    await tester.tap(speak);
    await tester.pumpAndSettle();
    expect(spoken(), ['help']);
  });

  testWidgets('every look and bigger words work at once, everywhere', (
    tester,
  ) async {
    await openApp(tester);
    for (final look in AppLook.values) {
      await settings.update(Settings(look: look, bigWords: true));
      await tester.pumpAndSettle();
      for (final panel in ['Keyboard', 'Search', 'Phrases']) {
        await tester.tap(barButton(panel));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$panel in $look');
      }
      await tester.tap(barButton('Home'));
      await tester.pumpAndSettle();
      expect(gridButtons, findsNWidgets(60));
    }
  });

  testWidgets('keyboard and search fit small screens', (tester) async {
    await openApp(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final size in const [Size(960, 600), Size(800, 360)]) {
      tester.view.physicalSize = size;
      for (final panel in ['Keyboard', 'Search', 'Phrases']) {
        await tester.tap(barButton(panel));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$panel at $size');
      }
    }
  });

  testWidgets('device Back leaves editing, not the app', (tester) async {
    await openApp(tester);
    await startEditing(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MessageBar), findsOneWidget);
  });

  testWidgets('nothing is reset unless a copy could be kept', (tester) async {
    final small = starter.withPage(starter.homePage.copyWith(rows: 2));
    final earlier = FakeEarlierVersions()..works = false;
    await openApp(tester, saved: small, earlier: earlier);
    await openSettings(tester);
    Future<void> reset() async {
      await tapSetting(tester, find.text('Reset all boards'));
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
    }

    await reset();
    expect(find.textContaining('Nothing was changed'), findsOneWidget);
    expect(store.saved, same(small));

    earlier.works = true;
    await reset();
    expect(store.saved, isNull);
    expect(earlier.kept.single, same(small));
  });

  testWidgets('a restore that cannot be saved changes nothing', (tester) async {
    final small = starter.withPage(starter.homePage.copyWith(rows: 2));
    final media = FakeMediaLibrary();
    MediaLibrary.instance = media;
    addTearDown(() => MediaLibrary.instance = MediaLibrary());
    await openApp(tester, saved: small, earlier: FakeEarlierVersions());
    final source = tester.state(find.byType(TalkScreen)) as BackupSource;
    const phrase = Phrase([AACButton(id: 'a', label: LocalizedText('hi'))]);
    final locked = Settings(passcode: Passcode('4821'));
    await settings.update(locked);
    final backup = BackupContents(
      vocabulary: starter,
      phrases: const [phrase],
      settings: const Settings(bigWords: true).toJson(),
    );

    store.failing = true;
    await expectLater(
      source.restore(backup),
      throwsA(isA<FileSystemException>()),
    );
    await tester.pumpAndSettle();
    expect(gridButtons, findsNWidgets(20));
    expect(phrases.phrases, isEmpty);
    expect(settings.value.bigWords, isFalse);

    store.failing = false;
    await source.restore(backup);
    await tester.pumpAndSettle();
    expect(settings.value.bigWords, isTrue);
    expect(settings.value.passcode!.matches('4821'), isTrue);
    expect(media.timesAdded, 2);
    expect(gridButtons, findsNWidgets(60));
    expect(phrases.phrases, hasLength(1));
  });

  testWidgets('editing fits small screens and large text', (tester) async {
    await openApp(tester);
    await startEditing(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final size in const [Size(960, 600), Size(800, 360)]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$size');
    }
  });

  testWidgets('a quick tap does not open settings', (tester) async {
    await openApp(tester);
    await tester.tap(barButton('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Try this voice'), findsNothing);
    expect(find.text('Press and hold to open settings.'), findsOneWidget);
  });

  testWidgets('resetting brings back the starter boards', (tester) async {
    await openApp(
      tester,
      saved: starter.withPage(starter.homePage.copyWith(rows: 2, columns: 3)),
    );
    expect(gridButtons, findsNWidgets(6));

    await openSettings(tester);
    await tapSetting(tester, find.text('Reset all boards'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    await closeSettings(tester);

    expect(gridButtons, findsNWidgets(60));
    expect(store.saved, isNull);
  });
}
