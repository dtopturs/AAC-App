import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/aac_models.dart';
import 'vocabulary_format.dart';

/// What was found on the device.
class LoadedBoards {
  /// Null if nothing is saved, or nothing saved could be read.
  final Vocabulary? vocabulary;

  /// True if some or all of the saved boards could not be read. The damaged
  /// data has been set aside, not deleted.
  final bool damaged;

  const LoadedBoards(this.vocabulary, {this.damaged = false});
}

/// Keeps the user's vocabulary on this device.
abstract interface class BoardStore {
  /// Reads whatever can be read. Never throws because of damaged data.
  Future<LoadedBoards> load();

  Future<void> save(Vocabulary vocabulary);

  /// Forgets the saved vocabulary, so the starter one is used again.
  Future<void> clear();
}

/// Stores everything as one value in the platform's preferences.
///
/// Used in the browser, which has no files. It is also where the first version
/// of the app saved on every platform.
class PrefsBoardStore implements BoardStore {
  static const storageKey = 'aac_boards';
  static const damagedKey = 'aac_boards_unreadable';

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  @override
  Future<LoadedBoards> load() async {
    final raw = await _prefs.getString(storageKey);
    if (raw == null) return const LoadedBoards(null);

    try {
      return LoadedBoards(
        readVocabulary(jsonDecode(raw) as Map<String, dynamic>),
      );
    } catch (e) {
      debugPrint('Saved boards are damaged: $e');
      await _prefs.setString(damagedKey, raw);
      return const LoadedBoards(null, damaged: true);
    }
  }

  @override
  Future<void> save(Vocabulary vocabulary) =>
      _prefs.setString(storageKey, jsonEncode(vocabulary.toJson()));

  @override
  Future<void> clear() => _prefs.remove(storageKey);
}
