import 'package:flutter/material.dart';
import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/practice/activities.dart';
import 'package:flutter_application_1/practice/dress_up_view.dart';
import 'package:flutter_application_1/practice/postcard_view.dart';
import 'package:flutter_application_1/practice/practice_rewards.dart';
import 'package:flutter_test/flutter_test.dart';

const _sizes = [
  Size(360, 300),
  Size(360, 640),
  Size(640, 360),
  Size(1100, 600),
];

final _cards = [
  for (final (index, place) in [null, ...Place.values].indexed)
    Postcard(
      time: DateTime(2026, 3, index + 1),
      title: place?.title ?? 'A title that is much longer than any real one',
      place: place,
      words: [
        const PostcardWord('tea', PictureRef(PictureSource.arasaac, '10148')),
        const PostcardWord('Have a very nice day', null),
        const PostcardWord('cake', PictureRef(PictureSource.arasaac, 'none')),
        const PostcardWord('more', null),
      ].take(index % 5).toList(),
    ),
];

void main() {
  /// Shows it on every screen, with normal and very large text.
  Future<void> onEveryScreen(
    WidgetTester tester,
    Widget child,
    Future<void> Function() check,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    for (final size in _sizes) {
      for (final textScale in const [1.0, 2.0]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey((size, textScale)),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: true,
                textScaler: TextScaler.linear(textScale),
              ),
              child: child!,
            ),
            home: Scaffold(body: child),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$size, $textScale');
        await check();
        expect(tester.takeException(), isNull, reason: '$size, $textScale');
      }
    }
  }

  Finder labelled(String label) => find.byWidgetPredicate(
    (widget) => widget is Semantics && widget.properties.label == label,
  );

  testWidgets('a postcard fits, and is read aloud when tapped', (tester) async {
    for (final card in _cards) {
      var taps = 0;
      await onEveryScreen(
        tester,
        SingleChildScrollView(
          child: PostcardView(card: card, onTap: () => taps++),
        ),
        () => tester.tapAt(
          tester.getTopLeft(labelled(card.spoken)) + const Offset(30, 30),
        ),
      );
      expect(taps, _sizes.length * 2);
    }
  });

  testWidgets('the album shows and says postcards', (tester) async {
    final spoken = <Postcard>[];
    var closed = 0;
    await onEveryScreen(
      tester,
      PostcardAlbum(
        cards: _cards,
        onSpeak: spoken.add,
        onClose: () => closed++,
      ),
      () async {
        await tester.tapAt(
          tester.getTopLeft(find.byType(PostcardView).first) +
              const Offset(30, 30),
        );
        expect(
          tester.getSize(find.byType(FilledButton)).height,
          greaterThanOrEqualTo(64),
        );
        await tester.tap(find.text('Back'));
        await tester.drag(find.byType(ListView), const Offset(0, -3000));
        await tester.pump();
      },
    );
    expect(spoken, everyElement(_cards.first));
    expect(spoken, hasLength(_sizes.length * 2));
    expect(closed, _sizes.length * 2);
  });

  testWidgets('an empty album says what will be there', (tester) async {
    await onEveryScreen(
      tester,
      PostcardAlbum(cards: const [], onSpeak: (_) {}, onClose: () {}),
      () async => expect(find.text('Your postcards will be here.'), findsOne),
    );
  });

  testWidgets('every item can be reached and chosen', (tester) async {
    for (final choices in [
      const [TurtleItem.cap, TurtleItem.bowTie, TurtleItem.starShell],
      TurtleItem.values,
      const <TurtleItem>[],
    ]) {
      final chosen = <TurtleItem>[];
      await onEveryScreen(
        tester,
        DressUpView(
          choices: choices,
          wearing: const {TurtleItem.cap},
          onChoose: chosen.add,
          moves: true,
        ),
        () async {
          chosen.clear();
          for (final item in choices) {
            final card = labelled(item.title);
            await tester.ensureVisible(card);
            await tester.pump();
            expect(tester.getSize(card).shortestSide, greaterThanOrEqualTo(64));
            await tester.tap(card);
          }
          expect(chosen, choices);
        },
      );
    }
  });

  testWidgets('putting something on makes the turtle jump, then it is still', (
    tester,
  ) async {
    Future<void> show(Set<TurtleItem> wearing) => tester.pumpWidget(
      MaterialApp(
        home: DressUpView(
          choices: TurtleItem.values,
          wearing: wearing,
          onChoose: (_) {},
          moves: true,
        ),
      ),
    );
    await show(const {});
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isFalse);
    for (final wearing in const [
      {TurtleItem.cap},
      {TurtleItem.beanie},
    ]) {
      await show(wearing);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    }
    await tester.pumpWidget(const SizedBox());
  });
}
