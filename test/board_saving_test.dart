import 'dart:convert';
import 'dart:io';

import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/models/board_editing.dart';
import 'package:flutter_application_1/services/board_store.dart';
import 'package:flutter_application_1/services/file_board_store.dart';
import 'package:flutter_application_1/services/vocabulary_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _FullDisk extends FileBoardStore {
  _FullDisk(super.root);

  @override
  Future<void> save(Vocabulary vocabulary) =>
      throw const FileSystemException('disk full');
}

void main() {
  final version1Text = File('test/fixtures/boards_v1.json').readAsStringSync();
  final vocabulary = readVocabulary(
    jsonDecode(version1Text) as Map<String, dynamic>,
  );
  final resized = vocabulary.withPage(
    vocabulary.homePage.copyWith(rows: 4, columns: 8),
  );

  late Directory root;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    root = Directory.systemTemp.createTempSync('aac_test');
  });
  tearDown(() => root.deleteSync(recursive: true));

  Matcher sameAs(Vocabulary expected) => isA<Vocabulary>().having(
    (v) => jsonEncode(v.toJson()),
    'contents',
    jsonEncode(expected.toJson()),
  );

  final stores = <String, BoardStore Function()>{
    'preferences': PrefsBoardStore.new,
    'files': () => FileBoardStore(root, legacy: PrefsBoardStore()),
  };
  for (final MapEntry(key: name, value: open) in stores.entries) {
    group('saving in $name', () {
      test('starts empty, and is empty again after clearing', () async {
        expect((await open().load()).vocabulary, isNull);
        await open().save(vocabulary);
        await open().clear();
        expect((await open().load()).vocabulary, isNull);
      });

      test('brings back exactly what was saved', () async {
        final store = open();
        await store.save(vocabulary);
        await store.save(resized);
        expect((await open().load()).vocabulary, sameAs(resized));
      });

      test('opens boards saved by version 1, then keeps edits', () async {
        await SharedPreferencesAsync().setString(
          PrefsBoardStore.storageKey,
          version1Text,
        );
        final store = open();
        expect((await store.load()).vocabulary, sameAs(vocabulary));
        await store.save(resized);
        expect((await open().load()).vocabulary, sameAs(resized));
      });
    });
  }

  test('unreadable preferences are reported and kept', () async {
    final prefs = SharedPreferencesAsync();
    await prefs.setString(PrefsBoardStore.storageKey, '{broken');
    final loaded = await PrefsBoardStore().load();
    expect((loaded.vocabulary, loaded.damaged), (null, true));
    expect(await prefs.getString(PrefsBoardStore.damagedKey), '{broken');
  });

  group('files', () {
    File pageFile(String id) => File('${root.path}/vocabulary/pages/$id.json');

    test('an edit rewrites only the page it touched', () async {
      final store = FileBoardStore(root);
      await store.save(vocabulary);
      // If the store rewrote this page, the marker would disappear.
      pageFile('futbol_board').writeAsStringSync('marker');
      await store.save(resized);
      expect(pageFile('futbol_board').readAsStringSync(), 'marker');
      expect(jsonDecode(pageFile('home').readAsStringSync())['rows'], 4);
    });

    test('a half-written file from a crash is ignored', () async {
      await FileBoardStore(root).save(vocabulary);
      File('${pageFile('home').path}.tmp').writeAsStringSync('{"id": "ho');
      expect(
        (await FileBoardStore(root).load()).vocabulary,
        sameAs(vocabulary),
      );
      await FileBoardStore(root).save(resized);
      expect((await FileBoardStore(root).load()).vocabulary, sameAs(resized));
    });

    test(
      'a save that fails part-way still loads, and the next one works',
      () async {
        final store = FileBoardStore(root);
        await store.save(vocabulary);
        // A folder in the way makes writing the home page fail.
        final blocker = Directory('${pageFile('home').path}.tmp')..createSync();
        await expectLater(
          store.save(resized),
          throwsA(isA<FileSystemException>()),
        );
        expect(
          (await FileBoardStore(root).load()).vocabulary,
          sameAs(vocabulary),
        );

        blocker.deleteSync();
        await store.save(resized);
        expect((await FileBoardStore(root).load()).vocabulary, sameAs(resized));
      },
    );

    test('removed pages are deleted', () async {
      final store = FileBoardStore(root);
      await store.save(vocabulary);
      final smaller = vocabulary.copyWith(
        pages: {...vocabulary.pages}..remove('futbol_board'),
      );
      await store.save(smaller);
      expect(pageFile('futbol_board').existsSync(), isFalse);
      expect((await FileBoardStore(root).load()).vocabulary, sameAs(smaller));
    });

    List<Directory> setAside() => [
      for (final entity in root.listSync().whereType<Directory>())
        if (entity.path.contains(FileBoardStore.damagedPrefix)) entity,
    ];

    test('one damaged page does not take the others with it', () async {
      await FileBoardStore(root).save(resized);
      pageFile('futbol_board').writeAsStringSync('{broken');
      final loaded = await FileBoardStore(root).load();
      expect(loaded.damaged, isTrue);
      expect(loaded.vocabulary!.homePage.rows, 4);
      expect(loaded.vocabulary!.pages.keys, ['home', 'amazing_board']);
      final kept = File('${setAside().single.path}/pages/futbol_board.json');
      expect(kept.readAsStringSync(), '{broken');

      // It was saved again without the damage, so the next start is normal.
      final next = await FileBoardStore(root).load();
      expect(next.damaged, isFalse);
      expect(next.vocabulary, sameAs(loaded.vocabulary!));
    });

    test('a move that is cut short never loses the button', () async {
      for (final (from, to) in [
        ('home', 'futbol_board'),
        ('futbol_board', 'home'),
      ]) {
        final store = FileBoardStore(root);
        final boards = vocabulary.withPage(
          vocabulary.homePage.copyWith(rows: 7),
        );
        await store.clear();
        await store.save(boards);
        final id = boards.pages[from]!.buttonAt(0, 0)!.id;
        final blocker = Directory('${pageFile(from).path}.tmp')..createSync();
        await expectLater(
          store.save(boards.moveToPage(from, id, to)!),
          throwsA(isA<FileSystemException>()),
        );
        blocker.deleteSync();
        final left = (await FileBoardStore(root).load()).vocabulary!;
        expect(left.pages[to]!.buttons, contains(id), reason: '$from to $to');
      }
    });

    test('rescued boards are shown even if they cannot be saved', () async {
      await FileBoardStore(root).save(resized);
      pageFile('futbol_board').writeAsStringSync('{broken');
      final loaded = await _FullDisk(root).load();
      expect(loaded.damaged, isTrue);
      expect(loaded.vocabulary!.homePage.rows, 4);
      // The next start finds the same boards, and tries again.
      final next = await FileBoardStore(root).load();
      expect(next.damaged, isTrue);
      expect(next.vocabulary!.homePage.rows, 4);
    });

    test('every damaged home page is kept, even after new saves', () async {
      for (var i = 1; i <= 2; i++) {
        await FileBoardStore(root).save(vocabulary);
        pageFile('home').writeAsStringSync('{broken $i');
        final store = FileBoardStore(root);
        final loaded = await store.load();
        expect((loaded.vocabulary, loaded.damaged), (null, true));
        await store.save(resized);
        expect((await FileBoardStore(root).load()).vocabulary, sameAs(resized));
        expect(setAside(), hasLength(i));
      }
    });

    test('old boards still open if they cannot be moved to files', () async {
      await SharedPreferencesAsync().setString(
        PrefsBoardStore.storageKey,
        version1Text,
      );
      // A file where the folder should go makes every write fail.
      final blocker = File('${root.path}/vocabulary')..createSync();
      FileBoardStore open() => FileBoardStore(root, legacy: PrefsBoardStore());
      expect((await open().load()).vocabulary, sameAs(vocabulary));
      blocker.deleteSync();
      expect((await open().load()).vocabulary, sameAs(vocabulary));
      expect(await SharedPreferencesAsync().getKeys(), isEmpty);
    });
  });
}
