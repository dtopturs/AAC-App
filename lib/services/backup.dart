import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../models/aac_models.dart';
import '../models/phrase.dart';
import 'vocabulary_format.dart';

/// Everything needed to set the app up again on another device.
class BackupContents {
  final Vocabulary vocabulary;
  final List<Phrase> phrases;

  /// Photos and recordings, by file name.
  final Map<String, Uint8List> media;

  /// Downloaded ARASAAC pictures, by file name.
  final Map<String, Uint8List> symbols;

  /// Null in backups from before these were included, and in earlier versions.
  final Map<String, dynamic>? settings;
  final Map<String, dynamic>? practice;
  final Map<String, dynamic>? learned;

  const BackupContents({
    required this.vocabulary,
    required this.phrases,
    this.media = const {},
    this.symbols = const {},
    this.settings,
    this.practice,
    this.learned,
  });

  static const _version = 1;
  static const _maxSize = 500 << 20;
  static final _safeName = RegExp(r'^[A-Za-z0-9_-]+\.[a-z0-9]+$');

  /// One zip file.
  Uint8List toBytes() {
    final archive = Archive()
      ..add(
        ArchiveFile.string(
          'backup.json',
          jsonEncode({
            'version': _version,
            'vocabulary': vocabulary.toJson(),
            'phrases': [for (final phrase in phrases) phrase.toJson()],
            'settings': ?settings,
            'practice': ?practice,
            'learned': ?learned,
          }),
        ),
      );
    for (final MapEntry(key: name, value: bytes) in media.entries) {
      archive.add(ArchiveFile.bytes('media/$name', bytes));
    }
    for (final MapEntry(key: name, value: bytes) in symbols.entries) {
      archive.add(ArchiveFile.bytes('symbols/$name', bytes));
    }
    return ZipEncoder().encodeBytes(archive);
  }

  /// Reads a whole backup before anything is changed. Throws a
  /// [FormatException] if it isn't one, or is damaged.
  factory BackupContents.fromBytes(Uint8List bytes) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes, verify: true);
    } catch (e) {
      throw FormatException('Not a backup: $e');
    }
    final size = archive.files.fold(0, (total, file) => total + file.size);
    if (size > _maxSize) throw const FormatException('The backup is too large');

    final main = archive.findFile('backup.json');
    if (main == null) throw const FormatException('Not a backup of this app');
    try {
      final json =
          jsonDecode(utf8.decode(main.readBytes()!)) as Map<String, dynamic>;
      if (json['version'] != _version) {
        throw FormatException('Unknown backup version: ${json['version']}');
      }
      return BackupContents(
        vocabulary: readVocabulary(json['vocabulary'] as Map<String, dynamic>),
        phrases: [
          for (final phrase in json['phrases'] as List<dynamic>)
            Phrase.fromJson(phrase as Map<String, dynamic>),
        ],
        media: _filesIn(archive, 'media/'),
        symbols: _filesIn(archive, 'symbols/'),
        settings: json['settings'] as Map<String, dynamic>?,
        practice: json['practice'] as Map<String, dynamic>?,
        learned: json['learned'] as Map<String, dynamic>?,
      );
    } on FormatException {
      rethrow;
    } catch (e) {
      throw FormatException('The backup is damaged: $e');
    }
  }

  /// Only plain file names, so a backup can't write anywhere else.
  static Map<String, Uint8List> _filesIn(Archive archive, String folder) => {
    for (final file in archive.files)
      if (file.isFile && file.name.startsWith(folder))
        if (file.name.substring(folder.length) case final name
            when _safeName.hasMatch(name))
          name: file.readBytes()!,
  };
}

/// An automatic copy of the boards and phrases from an earlier day.
class EarlierVersion {
  final File file;
  final DateTime time;

  const EarlierVersion(this.file, this.time);

  Future<BackupContents> read() async {
    final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    return BackupContents(
      vocabulary: readVocabulary(json['vocabulary'] as Map<String, dynamic>),
      phrases: [
        for (final phrase in json['phrases'] as List<dynamic>)
          Phrase.fromJson(phrase as Map<String, dynamic>),
      ],
    );
  }
}

/// Keeps a few earlier versions on the device, in case a change goes wrong.
/// They are small: photos and recordings are never deleted, so they don't need
/// copying.
class EarlierVersions {
  static const _keep = 10;
  static const _apart = Duration(hours: 20);

  final Directory folder;

  EarlierVersions(Directory root) : folder = Directory('${root.path}/earlier');

  /// Newest first.
  Future<List<EarlierVersion>> list() async {
    if (!await folder.exists()) return const [];
    final found = <EarlierVersion>[];
    await for (final entity in folder.list()) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      final time = int.tryParse(name.replaceAll('.json', ''));
      if (!name.endsWith('.json') || time == null) continue;
      found.add(
        EarlierVersion(entity, DateTime.fromMillisecondsSinceEpoch(time)),
      );
    }
    return found..sort((a, b) => b.time.compareTo(a.time));
  }

  /// Keeps a copy, unless one was kept recently or nothing has changed. With
  /// [always], only an identical copy is skipped.
  Future<void> keep(
    Vocabulary vocabulary,
    List<Phrase> phrases, {
    bool always = false,
    DateTime? now,
  }) async {
    final time = now ?? DateTime.now();
    final text = jsonEncode({
      'vocabulary': vocabulary.toJson(),
      'phrases': [for (final phrase in phrases) phrase.toJson()],
    });
    final versions = await list();
    final newest = versions.firstOrNull;
    if (newest != null) {
      if (!always && time.difference(newest.time) < _apart) return;
      if (await newest.file.readAsString() == text) return;
    }
    await folder.create(recursive: true);
    final file = File('${folder.path}/${time.millisecondsSinceEpoch}.json');
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(text, flush: true);
    await temporary.rename(file.path);
    for (final old in versions.skip(_keep - 1)) {
      await old.file.delete();
    }
  }
}
