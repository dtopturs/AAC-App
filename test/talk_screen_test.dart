import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/models/settings.dart';
import 'package:flutter_application_1/services/alert_service.dart';
import 'package:flutter_application_1/services/board_store.dart';
import 'package:flutter_application_1/services/vocabulary_format.dart';
import 'package:flutter_application_1/state/phrases_controller.dart';
import 'package:flutter_application_1/state/settings_controller.dart';
import 'package:flutter_application_1/widgets/aac_grid_button.dart';
import 'package:flutter_application_1/widgets/message_bar.dart';
import 'package:flutter_application_1/widgets/notice.dart';
import 'package:flutter_application_1/widgets/side_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'speech_service_test.dart' show sendSpeechEvent;

class MemoryBoardStore implements BoardStore {
  Vocabulary? saved;
  bool failing = false;

  @override
  Future<LoadedBoards> load() async => LoadedBoards(saved);

  @override
  Future<void> save(Vocabulary vocabulary) async {
    if (failing) throw const FileSystemException('disk full');
    saved = vocabulary;
  }

  @override
  Future<void> clear() async => saved = null;
}

class FakeAlert implements AlertService {
  @override
  final ValueNotifier<bool> playing = ValueNotifier(false);
  bool works = true;

  @override
  Future<bool> play() async => playing.value = works;

  @override
  Future<void> stop() async => playing.value = false;

  @override
  void dispose() {}
}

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
  var speechWorks = true;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  List<String> spoken() => [
    for (final call in speechCalls)
      if (call.method ==
          'speak') // Android gets a map, other systems just the text.
        call.arguments is Map
            ? call.arguments['text'] as String
            : call.arguments as String,
  ];

  Future<void> openApp(
    WidgetTester tester, {
    Vocabulary? saved,
    Settings? withSettings,
  }) async {
    settings = SettingsController();
    phrases = PhrasesController();
    alert = FakeAlert();
    if (withSettings != null) await settings.update(withSettings);
    await settings.load();
    await phrases.load();
    store = MemoryBoardStore()..saved = saved;
    speechCalls = [];
    speechWorks = true;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async {
        speechCalls.add(call);
        if (call.method == 'speak') {
          if (!speechWorks) return 0;
          unawaited(sendSpeechEvent('speak.onStart'));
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
        alert: alert,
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

  Future<void> openGridSize(WidgetTester tester) async {
    await openSettings(tester);
    await tapSetting(tester, find.textContaining('Grid size of'));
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

    await tester.tap(find.text('Delete phrases'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('want more'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(phrases.phrases, hasLength(1));
    await tester.tap(find.text('want more'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(phrases.phrases, isEmpty);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(gridButtons, findsNWidgets(60));
  });

  testWidgets('deleting the last phrase does not endanger the next one', (
    tester,
  ) async {
    await openApp(tester);
    const button = AACButton(id: 'x', label: LocalizedText('hi'));
    await phrases.add([button]);
    await tester.tap(gridButton('want'));
    await tester.tap(barButton('Phrases'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete phrases'));
    await phrases.remove(phrases.phrases.single);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save this message'));
    await tester.pumpAndSettle();
    expect(find.text('Delete phrases'), findsOneWidget);
    expect(find.text('Done'), findsNothing);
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
    await closeSettings(tester);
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

    await openGridSize(tester);
    await tester.tap(find.text('Reset all boards'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    await closeSettings(tester);

    expect(gridButtons, findsNWidgets(60));
    expect(store.saved, isNull);
  });
}
