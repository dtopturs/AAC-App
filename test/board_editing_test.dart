import 'dart:convert';
import 'dart:io';

import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/models/board_editing.dart';
import 'package:flutter_application_1/services/board_store.dart';
import 'package:flutter_application_1/services/symbol_search.dart';
import 'package:flutter_application_1/services/vocabulary_format.dart';
import 'package:flutter_application_1/state/vocabulary_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  final starter = readVocabulary(
    jsonDecode(File('assets/vocab/starter.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  const word = AACButton(id: 'new', label: LocalizedText('coffee'));
  String text(Vocabulary boards) => jsonEncode(boards.toJson());

  /// Every slot holds a real button, and every button has exactly one slot.
  void expectSound(Vocabulary boards) {
    for (final page in boards.pages.values) {
      final placed = page.slots.expand((row) => row).nonNulls.toList();
      expect(placed.toSet(), page.buttons.keys.toSet(), reason: page.id);
      expect(placed.toSet(), hasLength(placed.length), reason: page.id);
    }
    expect(boards.pagesWithin('home').toSet(), boards.pages.keys.toSet());
  }

  test('a button can be added outside the old slots', () {
    final grown = starter.withPage(
      starter.homePage.copyWith(rows: 12, columns: 12),
    );
    final added = grown.putButton('home', (row: 11, column: 11), word);
    expect(added.homePage.buttonAt(11, 11)!.label.en, 'coffee');
    expectSound(added);
  });

  test('putting a button on another replaces it', () {
    final old = starter.homePage.buttonAt(0, 0)!;
    final changed = starter.putButton('home', (row: 0, column: 0), word);
    expect(changed.homePage.buttonAt(0, 0)!.id, 'new');
    expect(changed.homePage.buttons, isNot(contains(old.id)));
    expectSound(changed);
  });

  test('swapping moves only two buttons, and works with empty places', () {
    final food = starter.pages['food']!;
    final first = food.buttonAt(0, 6)!;
    final swapped = starter.swapSlots(
      'food',
      (row: 0, column: 6),
      (row: 6, column: 9),
    );
    expect(swapped.pages['food']!.buttonAt(6, 9)!.id, first.id);
    expect(swapped.pages['food']!.buttonAt(0, 6), isNull);
    expect(swapped.pages['food']!.buttonAt(0, 7)!.id, food.buttonAt(0, 7)!.id);
    expectSound(swapped);
  });

  test('renaming a folder renames its page', () {
    final folder = starter.homePage.buttons['home/folder-food']!;
    final changed = starter.changeButton(
      'home',
      folder.copyWith(label: const LocalizedText('Meals')),
    );
    expect(changed.pages['food']!.name.en, 'Meals');
  });

  test('moving to another page keeps the button whole, unless it is full', () {
    final id = starter.pages['fruit']!.buttons.keys.first;
    final moved = starter.moveToPage('fruit', id, 'drinks')!;
    expect(moved.pages['fruit']!.buttons, isNot(contains(id)));
    expect(moved.pages['drinks']!.buttons, contains(id));
    expectSound(moved);
    expect(starter.moveToPage('fruit', id, 'home'), isNull);
  });

  test('deleting a folder deletes what can no longer be reached', () {
    final changed = starter.deleteButton('home', 'home/folder-food');
    expect(changed.pages, isNot(contains('food')));
    expect(changed.pages, isNot(contains('korean_food')));
    expect(changed.pages, contains('drinks'));
    expectSound(changed);
  });

  test('a folder that can be reached another way survives', () {
    const link = AACButton(
      id: 'link',
      label: LocalizedText('Fruit'),
      action: ButtonAction.openFolder,
      targetPageId: 'fruit',
    );
    final linked = starter.putButton('drinks', (row: 6, column: 9), link);
    final changed = linked.deleteButton('home', 'home/folder-food');
    expect(changed.pages, contains('fruit'));
    expect(changed.pages, isNot(contains('meals')));
  });

  test('deleting a core word takes it out of every folder', () {
    final changed = starter.deleteButton('home', 'home/want');
    expect(changed.frozenRow, isNot(contains('home/want')));
    expect(changed.frozenRow, hasLength(9));
  });

  test('core words inside a deleted folder are taken out too', () {
    final kimchi = starter.pages['korean_food']!.buttons.keys.first;
    final boards = starter.setCoreWord(kimchi, true);
    expect(boards.frozenRow, hasLength(11));
    final changed = boards.deleteButton('home', 'home/folder-food');
    expect(changed.frozenRow, starter.frozenRow);
  });

  test('every change can be undone, and undo is saved', () async {
    final store = MemoryBoardStore();
    final boards = VocabularyController(store: store, starter: starter);
    boards.openPage('food');
    boards.openPage('fruit');
    await boards.change(starter.putButton('fruit', (row: 0, column: 0), word));
    await boards.change(
      boards.vocabulary.deleteButton('home', 'home/folder-food'),
    );
    // The open page is gone, so it falls back to one that exists.
    expect(boards.currentPage.id, 'home');
    expect(boards.canGoBack, isFalse);

    await boards.undo();
    expect(boards.vocabulary.pages['fruit']!.buttons, contains('new'));
    await boards.undo();
    expect(text(boards.vocabulary), text(starter));
    expect(text((await store.load()).vocabulary!), text(starter));
    expect(boards.canUndo, isFalse);
  });

  test('a page that was lost is written to disk again by undo', () async {
    final root = Directory.systemTemp.createTempSync('aac_undo');
    addTearDown(() => root.deleteSync(recursive: true));
    final boards = VocabularyController(
      store: openFileStore(root),
      starter: starter,
    );
    await boards.change(starter.deleteButton('home', 'home/folder-food'));
    await boards.undo();
    final LoadedBoards loaded = await openFileStore(root).load();
    expect(loaded.damaged, isFalse);
    expect(text(loaded.vocabulary!), text(starter));
  });

  group('picture search', () {
    final search = SymbolSearch.parse(
      File('assets/vocab/symbols.json').readAsStringSync(),
    );

    test('finds the exact word first, in English and Korean', () {
      expect(search.find('coffee').first.english, contains('coffee'));
      expect(search.find('할아버지').first.korean, contains('할아버지'));
      expect(search.find('  COFFEE ').first.id, search.find('coffee').first.id);
    });

    test('finds the start of words, and nothing for nothing', () {
      expect(search.find('elepha').first.english.first, 'elephant');
      expect(search.find('   '), isEmpty);
      expect(search.find('zzzzqq'), isEmpty);
      expect(search.find('a'), hasLength(60));
    });
  });
}
