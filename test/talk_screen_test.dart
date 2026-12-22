import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/models/phrase.dart';
import 'package:flutter_application_1/models/settings.dart';
import 'package:flutter_application_1/practice/practice_log.dart';
import 'package:flutter_application_1/practice/practice_prompts.dart';
import 'package:flutter_application_1/practice/practice_views.dart';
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

  testWidgets('core words stay in place in every folder, but not on home', (
    tester,
  ) async {
    final home = starter.homePage;
    final want = home.buttons.values.firstWhere((b) => b.label.en == 'want');
    final boards = starter.copyWith(frozenRow: [want.id]);
    await openApp(tester, saved: boards);
    expect(gridButton('want'), findsOneWidget);
    await tester.tap(gridButton('off'));
    await tester.pumpAndSettle();
    expect(gridButton('want'), findsOneWidget);
    await tester.tap(gridButton('want'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(MessageBar, 'want'), findsOneWidget);

    await settings.update(const Settings(showCoreWords: false));
    await tester.pumpAndSettle();
    expect(gridButton('want'), findsNothing);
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
      field('Say something different (optional)'),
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

  Finder practiceButton(String label) =>
      find.descendant(of: find.byType(PracticeBar), matching: find.text(label));

  testWidgets('a whole round of finding words, with hints that show the way', (
    tester,
  ) async {
    await openApp(tester, withSettings: const Settings(speakEachWord: false));
    await tester.tap(gridButton('more'));
    await tester.pumpAndSettle();
    await tester.tap(barButton('Practice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find words'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(MessageBar, 'more'), findsNothing);

    for (var i = 1; i <= 5; i++) {
      expect(find.text('$i of 5'), findsOneWidget);
      expect(spoken().last, startsWith('Find "'));
      await tester.tap(practiceButton('Hint'));
      await tester.tap(practiceButton('Hint'));
      await tester.pumpAndSettle();
      final ringed = find.descendant(
        of: find.byWidgetPredicate((w) => w is Highlight && w.on),
        matching: find.byType(AACGridButton),
      );
      await tester.tap(ringed);
      await tester.pump(const Duration(seconds: 8));
      await tester.pumpAndSettle();
      expect(spoken().last, startsWith('You found'));
      await tester.tap(practiceButton('Next'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Practice finished'), findsOneWidget);
    expect(find.textContaining('5 prompts with a hint'), findsOneWidget);
    expect(practice.rounds.single.withHints, 5);

    await tester.tap(find.text('Back to talking'));
    await tester.pumpAndSettle();
    // What was being said before is back.
    expect(find.widgetWithText(MessageBar, 'more'), findsOneWidget);
    expect(find.byType(PracticeBar), findsNothing);
  });

  testWidgets('a helper\'s own prompt is answered by speaking', (tester) async {
    await openApp(tester, withSettings: const Settings(speakEachWord: false));
    await openSettings(tester);
    await tapSetting(tester, find.text('Progress and your own prompts'));
    await tester.tap(find.text('Add a prompt'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Question or situation'), 'Lunch is ready.');
    final answers = field('Answers, separated by commas (optional)');
    await tester.enterText(answers, 'blorp');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.textContaining('not on the boards'), findsOneWidget);
    await tester.enterText(answers, 'all done, want more');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    final own = practice.ownPrompts.single;
    expect(own.kind, PracticeKind.situation);
    expect(own.answers, [
      ['all done'],
      ['want', 'more'],
    ]);
  });

  testWidgets('practice can be left at any time, also by saying stop', (
    tester,
  ) async {
    await openApp(tester, withSettings: const Settings(speakEachWord: false));
    for (final leave in [
      () => tester.tap(barButton('Practice')),
      () async {
        await tester.tap(gridButton('stop'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Speak'));
      },
    ]) {
      await tester.tap(barButton('Practice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Build phrases'));
      await tester.pumpAndSettle();
      // Not a phrase that "stop" answers.
      while (find.text('Say "stop it".').evaluate().isNotEmpty) {
        await tester.tap(practiceButton('Skip'));
        await tester.pumpAndSettle();
      }
      await leave();
      await tester.pumpAndSettle();
      expect(find.byType(PracticeBar), findsNothing);
      expect(gridButtons, findsNWidgets(60));
    }
  });

  testWidgets('the practice reply never talks over the person', (tester) async {
    await openApp(tester);
    await phrases.add([starter.homePage.buttons['home/25']!]);
    await practice.addPrompt(
      const PracticePrompt(PracticeKind.open, 'Own?', [], reply: 'Own reply.'),
    );
    await tester.tap(barButton('Practice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find words'));
    await tester.pumpAndSettle();
    await tester.tap(practiceButton('Hint'));
    await tester.tap(practiceButton('Hint'));
    await tester.pumpAndSettle();
    wordsEnd = false;
    await tester.tap(
      find.descendant(
        of: find.byWidgetPredicate((w) => w is Highlight && w.on),
        matching: find.byType(AACGridButton),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    // Before the reply starts, they say something else.
    await tester.tap(gridButton('help'));
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(spoken().last, 'help');
    expect(spoken().where((text) => text.startsWith('You found')), isEmpty);
  });

  testWidgets('saying stop is heard to its end', (tester) async {
    await openApp(tester, withSettings: const Settings(speakEachWord: false));
    await tester.tap(barButton('Practice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Your turn'));
    await tester.pumpAndSettle();
    await tester.tap(gridButton('stop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speak'));
    await tester.pumpAndSettle();
    expect(find.byType(PracticeBar), findsNothing);
    final lastSpeak = speechCalls.lastIndexWhere((c) => c.method == 'speak');
    final lastStop = speechCalls.lastIndexWhere((c) => c.method == 'stop');
    expect(spoken().last, 'stop');
    expect(lastStop, lessThan(lastSpeak));
  });

  testWidgets('the earlier message comes back however practice is left', (
    tester,
  ) async {
    for (final way in ['Home', 'Keyboard', 'Practice', 'Back']) {
      await tester.pumpWidget(const SizedBox());
      await openApp(tester);
      await tester.tap(gridButton('more'));
      await tester.tap(barButton('Practice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Build phrases'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 5; i++) {
        await tester.tap(practiceButton('Skip'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Practice finished'), findsOneWidget);
      await tester.tap(barButton(way));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(MessageBar, 'more'),
        findsOneWidget,
        reason: way,
      );
    }
  });

  testWidgets('the ring is brought into view on a small screen', (
    tester,
  ) async {
    await openApp(
      tester,
      saved: starter.withPage(starter.homePage.copyWith(rows: 8)),
    );
    tester.view.physicalSize = const Size(800, 360);
    await tester.pumpAndSettle();
    await tester.tap(barButton('Practice'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Find words'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find words'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      await tester.tap(practiceButton('Hint'));
      await tester.tap(practiceButton('Hint'));
      await tester.pumpAndSettle();
      final ringed = find.descendant(
        of: find.byWidgetPredicate((w) => w is Highlight && w.on),
        matching: find.byType(AACGridButton),
      );
      expect(ringed.hitTestable(), findsOneWidget);
      await tester.tap(practiceButton('Skip'));
      await tester.pumpAndSettle();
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

  testWidgets('practice fits small screens and large text', (tester) async {
    await openApp(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final size in const [Size(960, 600), Size(800, 360)]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      await tester.tap(barButton('Practice'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Start practicing'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 5; i++) {
        await tester.tap(practiceButton('Skip'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.ensureVisible(find.text('Back to talking'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to talking'));
      await tester.pumpAndSettle();
    }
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
