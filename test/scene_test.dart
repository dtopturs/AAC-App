import 'package:flutter/material.dart';
import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/practice/activities.dart';
import 'package:flutter_application_1/practice/confetti.dart';
import 'package:flutter_application_1/practice/practice_sounds.dart';
import 'package:flutter_application_1/practice/scene_view.dart';
import 'package:flutter_application_1/widgets/picture_view.dart';
import 'package:flutter_test/flutter_test.dart';

const _coffee = PictureRef(PictureSource.arasaac, '24479');
const _cake = PictureRef(PictureSource.arasaac, '2502');
const _tree = PictureRef(PictureSource.arasaac, '3057');

Widget _app(Widget child, {bool still = false}) => MediaQuery(
  data: MediaQueryData(disableAnimations: still),
  child: Localizations(
    locale: const Locale('en'),
    delegates: const [DefaultWidgetsLocalizations.delegate],
    child: Center(child: child),
  ),
);

Widget _scene(
  List<PictureRef?> items, {
  Place place = Place.cafe,
  Size size = const Size(400, 200),
  bool moves = true,
}) => SizedBox.fromSize(
  size: size,
  child: SceneView(place: place, items: items, moves: moves),
);

final _confettiPaint = find.descendant(
  of: find.byType(Confetti),
  matching: find.byType(CustomPaint),
);

void main() {
  testWidgets('every place fits every size, with any things in it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final place in Place.values) {
      for (final size in const [
        Size(180, 110),
        Size(300, 150),
        Size(1000, 420),
        Size(300, 700),
        Size(900, 60),
        Size.zero,
      ]) {
        for (final items in const <List<PictureRef?>>[
          [],
          [_coffee],
          [null, _cake],
          [_coffee, null, _tree],
          [_coffee, _coffee, _coffee],
        ]) {
          await tester.pumpWidget(
            _app(_scene(items, place: place, size: size)),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$place $size');
          expect(
            find.byType(PictureView),
            findsNWidgets(items.nonNulls.length),
          );
          final scene = tester.getRect(find.byType(SceneView));
          for (final picture in find.byType(PictureView).evaluate()) {
            final box = picture.renderObject! as RenderBox;
            final middle = box.localToGlobal(box.size.center(Offset.zero));
            // The turtle stands to the left of the pictures.
            expect(
              middle.dx,
              greaterThanOrEqualTo(scene.left + scene.width * 0.3),
            );
          }
        }
      }
    }
  });

  testWidgets('a new thing pops in while the others stay where they are', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_scene([null, _cake])));
    expect(tester.hasRunningAnimations, isFalse);
    final cake = tester.getRect(find.byType(PictureView));

    await tester.pumpWidget(_app(_scene([_coffee, _cake, null])));
    await tester.pump(const Duration(milliseconds: 60));
    final pictures = find.byType(PictureView);
    expect(tester.getRect(pictures.last), cake);
    final small = tester.getRect(pictures.first).width;
    await tester.pumpAndSettle();
    expect(tester.getRect(pictures.first).width, greaterThan(small));
    expect(tester.getRect(pictures.last), cake);
  });

  testWidgets('things just appear when nothing may move', (tester) async {
    for (final still in [true, false]) {
      await tester.pumpWidget(_app(_scene([], moves: still), still: still));
      await tester.pumpWidget(
        _app(_scene([_coffee], moves: still), still: still),
      );
      expect(tester.hasRunningAnimations, isFalse);
      final size = tester.getRect(find.byType(PictureView));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getRect(find.byType(PictureView)), size);

      // Swapping and removing work without moving too.
      await tester.pumpWidget(
        _app(_scene([_cake], moves: still), still: still),
      );
      await tester.pump();
      expect(find.byType(PictureView), findsOneWidget);
      await tester.pumpWidget(_app(_scene([null], moves: still), still: still));
      await tester.pump();
      expect(find.byType(PictureView), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a scene says where it is', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app(_scene([_coffee])));
    expect(find.bySemanticsLabel('At the cafe'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('confetti falls once and is gone', (tester) async {
    await tester.pumpWidget(_app(const Confetti()));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_confettiPaint, findsOneWidget);
    await tester.pumpAndSettle();
    expect(_confettiPaint, findsNothing);
    await tester.pumpWidget(_app(const Confetti()));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('confetti stays away when nothing may move', (tester) async {
    for (final still in [true, false]) {
      await tester.pumpWidget(
        _app(
          Confetti(key: ValueKey(still), moves: still),
          still: still,
        ),
      );
      expect(_confettiPaint, findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    }
  });

  testWidgets('sounds never get in the way', (tester) async {
    final sounds = PracticeSounds();
    await tester.runAsync(() async {
      await Future.wait([sounds.pop(), sounds.done()]);
      await sounds.pop();
      sounds.dispose();
      await sounds.done();
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    PracticeSounds().dispose();
    expect(tester.takeException(), isNull);
  });
}
