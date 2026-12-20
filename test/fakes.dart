import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_application_1/models/aac_models.dart';
import 'package:flutter_application_1/services/alert_service.dart';
import 'package:flutter_application_1/models/phrase.dart';
import 'package:flutter_application_1/services/backup.dart';
import 'package:flutter_application_1/services/board_store.dart';
import 'package:flutter_application_1/services/file_board_store.dart';
import 'package:flutter_application_1/services/media_library.dart';

class MemoryBoardStore implements BoardStore {
  Vocabulary? saved;
  bool failing = false;

  @override
  Future<LoadedBoards> load() async => LoadedBoards(saved);

  @override
  Future<void> save(Vocabulary vocabulary) async {
    if (failing) throw const FileSystemException('disk full');
    saved = vocabulary;
  }

  @override
  Future<void> clear() async => saved = null;
}

class FakeAlert implements AlertService {
  @override
  final ValueNotifier<bool> playing = ValueNotifier(false);
  bool works = true;

  @override
  Future<bool> play() async => playing.value = works;

  @override
  Future<void> stop() async => playing.value = false;

  @override
  void dispose() {}
}

BoardStore openFileStore(Directory root) => FileBoardStore(root);

class FakeEarlierVersions implements EarlierVersions {
  final List<Vocabulary> kept = [];
  bool works = true;

  @override
  Directory get folder => Directory.systemTemp;

  @override
  Future<List<EarlierVersion>> list() async => const [];

  @override
  Future<void> keep(
    Vocabulary vocabulary,
    List<Phrase> phrases, {
    bool always = false,
    DateTime? now,
  }) async {
    if (!works) throw const FileSystemException('disk full');
    kept.add(vocabulary);
  }
}

/// Real files can't be used under the simulated clock of widget tests.
class FakeMediaLibrary extends MediaLibrary {
  int timesAdded = 0;

  @override
  Future<void> addFiles(
    Map<String, Uint8List> media,
    Map<String, Uint8List> symbols,
  ) async => timesAdded++;
}
