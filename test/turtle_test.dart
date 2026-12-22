import 'package:flutter/material.dart';
import 'package:flutter_application_1/models/settings.dart';
import 'package:flutter_application_1/practice/speech_bubble.dart';
import 'package:flutter_application_1/practice/turtle_preview_screen.dart';
import 'package:flutter_application_1/practice/turtle_view.dart';
import 'package:flutter_application_1/practice/turtle_voice.dart';
import 'package:flutter_application_1/services/speech_service.dart';
import 'package:flutter_application_1/state/settings_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  testWidgets('every mood plays, follows any other, and can keep still', (
    tester,
  ) async {
    await tester.runAsync(AssetLottie('assets/turtle/turtle.json').load);
    Widget turtle(TurtleMood mood, {bool moves = true}) => Center(
      child: TurtleView(mood: mood, moves: moves),
    );
    for (final before in TurtleMood.values) {
      for (final after in TurtleMood.values) {
        await tester.pumpWidget(turtle(before));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpWidget(turtle(after));
        for (var i = 0; i < 16; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(turtle(before, moves: false));
      expect(tester.hasRunningAnimations, isFalse);
    }
  });

  testWidgets('the turtle keeps still when the device asks for it', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Center(child: TurtleView(mood: TurtleMood.happy)),
      ),
    );
    await tester.pumpAndSettle();
  });

  test('the turtle never uses the voice of the person', () {
    VoiceChoice american(String name) => VoiceChoice('en-us-x-$name', 'en-US');
    final voices = [
      american('iom-local'),
      american('tpd-local'),
      american('iom-network'),
    ];
    expect(turtleVoice(voices, null)!.name, 'en-us-x-iom-local');
    expect(
      turtleVoice(voices, american('iom-network'))!.name,
      'en-us-x-tpd-local',
    );
    const one = VoiceChoice('Daniel', 'en-GB');
    const two = VoiceChoice('Kate', 'en-GB');
    expect(turtleVoice([one, two], one), two);
    expect(turtleVoice([one], one), isNull);
    expect(turtleVoice([one, two], null), isNull);
  });

  testWidgets('the preview fits small screens and large text', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    for (final size in const [
      Size(360, 640),
      Size(640, 360),
      Size(1280, 800),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(size),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: const TextScaler.linear(2),
            ),
            child: child!,
          ),
          home: TurtlePreviewScreen(
            speech: SpeechService(),
            settings: SettingsController(),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 6));
      await tester.ensureVisible(find.text('Happy'));
      await tester.pump();
      await tester.tap(find.text('Happy'));
      await tester.pump(const Duration(seconds: 12));
      expect(tester.takeException(), isNull);
      expect(find.widgetWithText(SpeechBubble, 'Tea! Good choice!'), findsOne);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 12));
  });
}
