import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/models/settings.dart';
import 'package:flutter_application_1/practice/practice_rewards.dart';
import 'package:flutter_application_1/practice/turtle_outfit.dart';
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

  test(
    'every item becomes part of the animation, and the file stays as is',
    () async {
      final text = File('assets/turtle/turtle.json').readAsStringSync();
      final file = jsonDecode(text) as Map<String, dynamic>;
      for (final item in TurtleItem.values) {
        final dressed = dressTurtle(file, {item});
        final layers = dressed['assets'][0]['layers'] as List<dynamic>;
        final numbers = [for (final layer in layers) layer['ind']];
        expect(numbers.toSet(), hasLength(numbers.length));
        final added = layers.where((layer) => layer['nm'] == item.name);
        expect(added, isNotEmpty);
        for (final layer in added) {
          expect(numbers, contains(layer['parent']));
        }
        final turtle = await LottieComposition.fromBytes(
          utf8.encode(jsonEncode(dressed)),
        );
        expect(turtle.warnings, isEmpty);
        LottieDrawable(turtle).setProgress(0.6);
      }
      expect(jsonEncode(file), jsonEncode(jsonDecode(text)));
    },
  );

  test('one item for every spot can be worn, and nothing is fine too', () {
    final file = jsonDecode(
      File('assets/turtle/turtle.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    const outfit = {
      TurtleItem.cap,
      TurtleItem.sunglasses,
      TurtleItem.bowTie,
      TurtleItem.starShell,
    };
    final names = [
      for (final layer
          in dressTurtle(file, outfit)['assets'][0]['layers'] as List<dynamic>)
        layer['nm'],
    ];
    expect(names, containsAll([for (final item in outfit) item.name]));
    expect(dressTurtle(file, const {}), same(file));
    expect(dressTurtle(const {'assets': []}, outfit)['assets'], isEmpty);
  });

  testWidgets('old clothes stay on until the new ones are ready', (
    tester,
  ) async {
    LottieComposition? shown() =>
        tester.widget<Lottie>(find.byType(Lottie)).composition;
    // One set that changes, as a caller may do.
    final wearing = <TurtleItem>{};
    await tester.runAsync(() => loadTurtle(const {}));
    final turtle = GlobalKey();
    Future<void> show() => tester.pumpWidget(
      Center(
        child: TurtleView(key: turtle, wearing: wearing, moves: false),
      ),
    );
    await show();
    final plain = shown();
    expect(plain, isNotNull);

    wearing.add(TurtleItem.beanie);
    await show();
    expect(shown(), same(plain));
    for (var i = 0; i < 200 && identical(shown(), plain); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(shown(), same(loadedTurtle({TurtleItem.beanie})));
    expect(shown(), isNot(same(plain)));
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
