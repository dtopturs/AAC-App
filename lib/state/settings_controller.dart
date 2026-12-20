import 'package:flutter/foundation.dart';

import '../models/settings.dart';
import '../services/json_store.dart';

/// Holds the settings and saves every change.
class SettingsController extends ChangeNotifier {
  final JsonStore _store;
  Settings _value = const Settings();

  SettingsController([JsonStore? store])
    : _store = store ?? JsonStore('aac_settings');

  Settings get value => _value;

  Future<void> load() async {
    _value =
        await _store.load(
          (json) => Settings.fromJson(json as Map<String, dynamic>),
        ) ??
        _value;
  }

  /// Applies the change right away. The future fails if it wasn't saved.
  Future<void> update(Settings settings) {
    _value = settings;
    notifyListeners();
    return _store.save(settings.toJson());
  }
}
