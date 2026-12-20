import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps one small piece of JSON in the platform's preferences.
class JsonStore {
  final String key;
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  /// The last save. Each one waits for the one before, so the newest wins.
  Future<void> _lastSave = Future.value();

  JsonStore(this.key);

  /// Reads the saved value with [parse]. Null if there is none, or if it is
  /// damaged, in which case a copy is kept.
  Future<T?> load<T>(T Function(Object? json) parse) async {
    String? raw;
    try {
      raw = await _prefs.getString(key);
      return raw == null ? null : parse(jsonDecode(raw));
    } catch (e) {
      debugPrint('Loading $key failed: $e');
      if (raw != null) {
        try {
          await _prefs.setString('${key}_damaged', raw);
        } catch (e) {
          debugPrint('Keeping the damaged $key failed: $e');
        }
      }
      return null;
    }
  }

  Future<void> save(Object? json) {
    final text = jsonEncode(json);
    final result = _lastSave.then((_) => _prefs.setString(key, text));
    _lastSave = result.catchError((_) {});
    return result;
  }
}
