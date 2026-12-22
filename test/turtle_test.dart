import 'package:flutter/material.dart';
import 'package:flutter_application_1/models/settings.dart';
import 'package:flutter_application_1/practice/turtle_view.dart';
import 'package:flutter_application_1/practice/turtle_voice.dart';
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
}
