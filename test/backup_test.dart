import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/models/phrase.dart';
import 'package:flutter_application_1/services/backup.dart';
import 'package:flutter_application_1/services/media_library.dart';
import 'package:flutter_application_1/services/vocabulary_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final starter = readVocabulary(
    jsonDecode(File('assets/vocab/starter.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  const phrase = Phrase([AACButton(id: 'a', label: LocalizedText('hi'))]);
  final photo = Uint8List.fromList([1, 2, 3]);
  String text(Vocabulary boards) => jsonEncode(boards.toJson());

  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('aac_backup'));
  tearDown(() => root.deleteSync(recursive: true));

  test('a backup brings back boards, phrases, photos and pictures', () async {
    final bytes = BackupContents(
      vocabulary: starter,
      phrases: const [phrase],
      media: {'photo-1.jpg': photo},
      symbols: {'123.png': photo},
      settings: const {'speed': 1.2},
      practice: const {'own': <Object>[]},
      learned: const {
        'i': {'want': 3},
      },
    ).toBytes();

    final contents = BackupContents.fromBytes(bytes);
    expect(text(contents.vocabulary), text(starter));
    expect(contents.phrases.single.textIn('en'), 'hi');
    expect(contents.settings, {'speed': 1.2});
    expect(contents.practice, {'own': <Object>[]});
    expect(contents.learned, {
      'i': {'want': 3},
    });

    final library = MediaLibrary(root: root, included: const {});
    await library.addFiles(contents.media, contents.symbols);
    expect(library.mediaFile('photo-1.jpg').readAsBytesSync(), photo);
    expect(library.hasSymbol('123'), isTrue);
    expect(await library.allMedia(), {'photo-1.jpg': photo});
  });

  test('damaged and unrelated files are refused', () {
    final good = BackupContents(
      vocabulary: starter,
      phrases: const [],
    ).toBytes();
    final broken = Uint8List.fromList(good)
      ..fillRange(good.length ~/ 3, good.length ~/ 2, 0);
    final other = ZipEncoder().encodeBytes(
      Archive()..add(ArchiveFile.string('letter.txt', 'hello')),
    );
    final homeless = ZipEncoder().encodeBytes(
      Archive()..add(
        ArchiveFile.string(
          'backup.json',
          '{"version":1,"vocabulary":{"version":2,"homePageId":"x","pages":[]},'
              '"phrases":[]}',
        ),
      ),
    );
    for (final bytes in [
      broken,
      other,
      homeless,
      Uint8List.fromList(utf8.encode('not a zip')),
      Uint8List(0),
    ]) {
      expect(() => BackupContents.fromBytes(bytes), throwsFormatException);
    }
  });

  test('a backup cannot write outside its folders', () {
    final bytes = ZipEncoder().encodeBytes(
      Archive()
        ..add(
          ArchiveFile.string(
            'backup.json',
            jsonEncode({
              'version': 1,
              'vocabulary': starter.toJson(),
              'phrases': <Object>[],
            }),
          ),
        )
        ..add(ArchiveFile.bytes('media/../../evil.jpg', photo))
        ..add(ArchiveFile.bytes('media/sub/evil.jpg', photo))
        ..add(ArchiveFile.bytes('media/good.jpg', photo)),
    );
    expect(BackupContents.fromBytes(bytes).media.keys, ['good.jpg']);
  });

  group('earlier versions', () {
    final day = DateTime(2026, 1, 1);

    test('are kept once a day, only when something changed', () async {
      final earlier = EarlierVersions(root);
      expect(await earlier.list(), isEmpty);
      await earlier.keep(starter, const [], now: day);
      final changed = starter.withPage(starter.homePage.copyWith(rows: 5));
      await earlier.keep(
        changed,
        const [],
        now: day.add(const Duration(hours: 1)),
      );
      expect(await earlier.list(), hasLength(1));
      await earlier.keep(
        starter,
        const [],
        now: day.add(const Duration(days: 1)),
      );
      expect(await earlier.list(), hasLength(1));
      await earlier.keep(changed, const [
        phrase,
      ], now: day.add(const Duration(days: 1)));
      final versions = await earlier.list();
      expect(versions, hasLength(2));
      final newest = await versions.first.read();
      expect(newest.vocabulary.homePage.rows, 5);
      expect(newest.phrases, hasLength(1));
      expect(text((await versions.last.read()).vocabulary), text(starter));
    });

    test('are always kept before something is replaced', () async {
      final earlier = EarlierVersions(root);
      await earlier.keep(starter, const [], now: day);
      await earlier.keep(
        starter,
        const [phrase],
        now: day.add(const Duration(minutes: 1)),
        always: true,
      );
      expect(await earlier.list(), hasLength(2));
    });

    test('the oldest are dropped', () async {
      final earlier = EarlierVersions(root);
      for (var i = 0; i < 14; i++) {
        await earlier.keep(
          starter.withPage(starter.homePage.copyWith(rows: i + 1)),
          const [],
          now: day.add(Duration(days: i)),
        );
      }
      final versions = await earlier.list();
      expect(versions, hasLength(10));
      expect(versions.first.time, day.add(const Duration(days: 13)));
    });
  });
}
