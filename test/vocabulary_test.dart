import 'dart:convert';
import 'dart:io';

import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/services/vocabulary_format.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  group('the starter vocabulary', () {
    final starter = readVocabulary(readJson('assets/vocab/starter.json'));
    final buttons = [
      for (final page in starter.pages.values) ...page.buttons.values,
    ];

    test('has no repeated button ids', () {
      expect(buttons.map((b) => b.id).toSet(), hasLength(buttons.length));
    });

    test('ships exactly the pictures it uses', () {
      expect(buttons.map((b) => b.picture?.source).nonNulls.toSet(), {
        PictureSource.arasaac,
      });
      final shipped = [
        for (final file in Directory('assets/symbols').listSync())
          if (file.path.endsWith('.png')) file.uri.pathSegments.last,
      ];
      expect(
        shipped.toSet(),
        buttons
            .map((b) => b.picture?.id)
            .nonNulls
            .map((id) => '$id.png')
            .toSet(),
      );
    });

    test('can reach every page from home', () {
      final reached = <String>{};
      void visit(String id) {
        if (!reached.add(id)) return;
        for (final button in starter.pages[id]!.buttons.values) {
          if (button.targetPageId != null) visit(button.targetPageId!);
        }
      }

      visit(starter.homePageId);
      expect(reached, starter.pages.keys.toSet());
    });

    test('shows every button on its page', () {
      for (final page in starter.pages.values) {
        expect(page.buttonsOutside(page.rows, page.columns), 0);
        expect(
          page.slots.expand((row) => row).nonNulls.toSet(),
          page.buttons.keys.toSet(),
        );
      }
    });

    test('has folders that all open, and every slot has a button', () {
      for (final button in buttons) {
        if (button.action != ButtonAction.openFolder) continue;
        expect(starter.pages, contains(button.targetPageId));
      }
      for (final page in starter.pages.values) {
        for (final id in page.slots.expand((row) => row).nonNulls) {
          expect(page.buttons, contains(id));
        }
      }
    });
  });

  group('boards saved by version 1', () {
    final old = readJson('test/fixtures/boards_v1.json');
    final oldBoards = old['data']['boards'] as Map<String, dynamic>;

    test('keep every button in the same place', () {
      final vocabulary = readVocabulary(old);
      expect(vocabulary.pages.keys, oldBoards.keys);
      for (final page in vocabulary.pages.values) {
        final board = oldBoards[page.id] as Map<String, dynamic>;
        final order = board['order'] as List<dynamic>;
        for (var row = 0; row < order.length; row++) {
          for (var column = 0; column < order[row].length; column++) {
            final oldButton = board['buttons'][order[row][column]];
            expect(page.buttonAt(row, column)?.label.en, oldButton?['label']);
          }
        }
      }
    });

    test('keep folders, navigation buttons and grid sizes', () {
      oldBoards['home']['rows'] = 4;
      final vocabulary = readVocabulary(old);
      final home = vocabulary.homePage;
      expect((home.rows, home.columns), (4, 10));
      expect(home.buttonAt(5, 8)!.action, ButtonAction.openFolder);
      expect(home.buttonAt(5, 8)!.targetPageId, 'futbol_board');
      final folder = vocabulary.pages['futbol_board']!;
      expect(folder.rows, 6);
      expect(folder.buttonAt(5, 0)!.action, ButtonAction.home);
      expect(folder.buttonAt(5, 9)!.action, ButtonAction.back);
    });
  });

  test('old pictures are replaced, and nothing else changes', () {
    final starter = readVocabulary(readJson('assets/vocab/starter.json'));
    final old = readVocabulary(readJson('test/fixtures/boards_v1.json'));
    final photo = old.homePage
        .buttonAt(0, 1)!
        .withPicture(const PictureRef(PictureSource.photo, 'me.jpg'));
    final saved = old.withPage(
      old.homePage.copyWith(
        rows: 5,
        buttons: {...old.homePage.buttons, photo.id: photo},
      ),
    );

    final home = replaceOldPictures(saved, starter).homePage;
    expect(home.rows, 5);
    expect(home.buttonAt(0, 1)!.picture!.id, 'me.jpg');
    expect(home.buttonAt(0, 4)!.label.en, 'help');
    expect(
      home.buttonAt(0, 4)!.picture!.id,
      starter.homePage.buttonAt(0, 4)!.picture!.id,
    );
    expect(
      home.buttons.values.where(
        (b) => b.picture?.source == PictureSource.asset,
      ),
      isEmpty,
    );
  });

  test('missing pages come back from the starter, saved ones stay', () {
    final starter = readVocabulary(readJson('assets/vocab/starter.json'));
    final home = starter.homePage.copyWith(rows: 5);
    final onlyHome = starter.copyWith(pages: {'home': home});
    final restored = restoreMissingPages(onlyHome, starter);
    expect(restored.pages.keys.toSet(), starter.pages.keys.toSet());
    expect(restored.homePage.rows, 5);
    expect(restoreMissingPages(starter, starter), same(starter));
  });

  test('core words exist on the home page', () {
    final starter = readVocabulary(readJson('assets/vocab/starter.json'));
    expect(starter.frozenRow, hasLength(10));
    for (final id in starter.frozenRow) {
      expect(starter.homePage.buttons, contains(id));
    }
  });

  test('boards saved by the last version get new pictures and core words', () {
    final starter = readVocabulary(readJson('assets/vocab/starter.json'));
    AACButton find(Vocabulary boards, String id) =>
        boards.homePage.buttons[id]!;
    final home = starter.homePage;
    final saved = starter
        .withPage(
          home.copyWith(
            rows: 5,
            buttons: {
              ...home.buttons,
              for (final id in ['home/yes', 'home/some'])
                id: home.buttons[id]!.withPicture(
                  const PictureRef(PictureSource.arasaac, 'not-included'),
                ),
            },
          ),
        )
        .copyWith(frozenRow: []);
    final updated = updateSavedBoards(saved, starter);
    expect(find(updated, 'home/yes').picture!.id, '5583');
    expect(find(updated, 'home/some').picture, isNull);
    expect(updated.homePage.rows, 5);
    expect(updated.frozenRow, starter.frozenRow);
  });

  test('boards from version 1 get core words by matching the word', () {
    final starter = readVocabulary(readJson('assets/vocab/starter.json'));
    final old = readVocabulary(readJson('test/fixtures/boards_v1.json'));
    final updated = updateSavedBoards(old, starter);
    final words = [
      for (final id in updated.frozenRow)
        updated.homePage.buttons[id]!.label.en,
    ];
    // That home page had no "I".
    expect(words, [
      'you', 'want', 'like', "don't", 'help', 'more', 'stop', 'yes', 'no', //
    ]);
  });

  test('every button field survives saving', () {
    const button = AACButton(
      id: 'b',
      label: LocalizedText('water', ko: '물'),
      speech: LocalizedText('some water'),
      picture: PictureRef(PictureSource.arasaac, '2248'),
      wordType: WordType.noun,
      color: 0xFFFFCC00,
      action: ButtonAction.openFolder,
      targetPageId: 'drinks',
      audioFile: 'water.m4a',
      hidden: true,
    );
    final json = jsonEncode(button.toJson());
    final loaded = AACButton.fromJson(jsonDecode(json) as Map<String, dynamic>);
    expect(jsonEncode(loaded.toJson()), json);
    expect(button.toJson(), hasLength(10));
    expect(loaded.label.of('ko'), '물');
    // What is said matches the Korean word shown, not the English speech.
    expect(loaded.spoken.of('en'), 'some water');
    expect(loaded.spoken.of('ko'), '물');
  });

  test('a newer or homeless vocabulary is refused', () {
    expect(() => readVocabulary({'version': 99}), throwsFormatException);
    expect(
      () => readVocabulary({'version': 2, 'homePageId': 'x', 'pages': []}),
      throwsFormatException,
    );
  });
}
