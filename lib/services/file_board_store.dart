import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/aac_models.dart';
import 'board_store.dart';
import 'vocabulary_format.dart';

/// Stores the vocabulary as JSON files: one index, plus one file per page so
/// an edit only rewrites the page it touched.
///
/// Every file is written under a temporary name and then renamed, so losing
/// power part-way leaves the previous version of the file in place.
class FileBoardStore implements BoardStore {
  /// Damaged boards are kept in folders with this name plus the time.
  static const damagedPrefix = 'vocabulary_damaged_';

  /// The app's private folder. This class only uses sub-folders of it.
  final Directory root;

  /// Where an older version of the app may have left a vocabulary.
  final BoardStore? legacy;

  /// What is on disk now, or null if that isn't known.
  Vocabulary? _onDisk;

  FileBoardStore(this.root, {this.legacy});

  Directory get _folder => Directory('${root.path}/vocabulary');
  Directory get _pagesFolder => Directory('${_folder.path}/pages');
  File get _index => File('${_folder.path}/vocabulary.json');

  File _pageFile(String pageId) =>
      File('${_pagesFolder.path}/${Uri.encodeComponent(pageId)}.json');

  @override
  Future<LoadedBoards> load() async {
    if (!await _index.exists()) return _importLegacy();

    try {
      final index = await _readJson(_index);
      final pages = await Future.wait([
        for (final id in index['pageIds'] as List<dynamic>)
          _readJson(_pageFile(id as String)),
      ]);
      return LoadedBoards(_onDisk = readVocabulary({...index, 'pages': pages}));
    } catch (e) {
      debugPrint('Saved boards are damaged: $e');
      return LoadedBoards(await _rescue(), damaged: true);
    }
  }

  Future<LoadedBoards> _importLegacy() async {
    final found = await legacy?.load();
    final vocabulary = found?.vocabulary;
    if (vocabulary == null) return found ?? const LoadedBoards(null);
    try {
      await save(vocabulary);
      await legacy!.clear();
    } catch (e) {
      // It is still safe in the old place, so use it and move it next time.
      debugPrint('Moving the saved boards failed: $e');
    }
    return found!;
  }

  /// Moves the damaged boards aside, and saves again the pages that are fine.
  /// Returns null if there is no usable home page.
  Future<Vocabulary?> _rescue() async {
    final time = DateTime.now().millisecondsSinceEpoch;
    final aside = Directory('${root.path}/$damagedPrefix$time');
    Vocabulary? rescued;
    try {
      final index = await _readJson(_index);
      final pages = <Map<String, dynamic>>[];
      for (final id in index['pageIds'] as List<dynamic>) {
        try {
          final page = await _readJson(_pageFile(id as String));
          BoardPage.fromJson(page);
          pages.add(page);
        } catch (e) {
          debugPrint('Page $id is lost: $e');
        }
      }
      rescued = readVocabulary({...index, 'pages': pages});
    } catch (e) {
      debugPrint('No saved boards could be rescued: $e');
    }
    await _folder.rename(aside.path);
    if (rescued == null) return null;
    try {
      await save(rescued);
    } catch (e) {
      // Put the originals back, so the next start can try again.
      debugPrint('Saving the rescued boards failed: $e');
      if (await _folder.exists()) await _folder.delete(recursive: true);
      await aside.rename(_folder.path);
    }
    return rescued;
  }

  @override
  Future<void> save(Vocabulary vocabulary) async {
    final previous = _onDisk;
    // Until every write has finished, the state on disk is uncertain. If one
    // fails, the next save then writes everything again.
    _onDisk = null;
    await _pagesFolder.create(recursive: true);

    final added = <BoardPage>[];
    final changed = <BoardPage>[];
    for (final page in vocabulary.pages.values) {
      final old = previous?.pages[page.id];
      if (old == null) {
        added.add(page);
      } else if (!identical(old, page)) {
        changed.add(page);
      }
    }

    // New pages go first, then the index that lists them, then the pages that
    // may link to them. Stopping at any point leaves files that still load.
    for (final page in added) {
      await _writeJson(_pageFile(page.id), page.toJson());
    }
    await _writeJson(_index, {
      'version': Vocabulary.version,
      'homePageId': vocabulary.homePageId,
      'frozenRow': vocabulary.frozenRow,
      'pageIds': vocabulary.pages.keys.toList(),
    });
    // Pages that gained a button go first. Stopping in the middle of moving one
    // then leaves it in two places rather than in none.
    bool gained(BoardPage page) {
      final old = previous!.pages[page.id]!.buttons;
      return page.buttons.keys.any((id) => !old.containsKey(id));
    }

    for (final page in [
      ...changed.where(gained),
      ...changed.where((page) => !gained(page)),
    ]) {
      await _writeJson(_pageFile(page.id), page.toJson());
    }

    for (final id in previous?.pages.keys ?? const <String>[]) {
      if (vocabulary.pages.containsKey(id)) continue;
      final file = _pageFile(id);
      if (await file.exists()) await file.delete();
    }
    _onDisk = vocabulary;
  }

  @override
  Future<void> clear() async {
    _onDisk = null;
    await legacy?.clear();
    if (await _folder.exists()) await _folder.delete(recursive: true);
  }

  Future<Map<String, dynamic>> _readJson(File file) async =>
      jsonDecode(await file.readAsString()) as Map<String, dynamic>;

  Future<void> _writeJson(File file, Map<String, dynamic> json) async {
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(jsonEncode(json), flush: true);
    await temporary.rename(file.path);
  }
}
