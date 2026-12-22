import 'package:flutter/foundation.dart';

import '../services/json_store.dart';
import 'practice_prompts.dart';
import 'practice_session.dart';

/// One finished round.
class PracticeRound {
  final DateTime time;
  final int onTheirOwn;
  final int withHints;
  final int skipped;

  const PracticeRound(this.time, this.onTheirOwn, this.withHints, this.skipped);

  factory PracticeRound.fromJson(Map<String, dynamic> json) => PracticeRound(
    DateTime.fromMillisecondsSinceEpoch(json['time'] as int),
    json['own'] as int,
    json['hints'] as int,
    json['skipped'] as int,
  );

  Map<String, dynamic> toJson() => {
    'time': time.millisecondsSinceEpoch,
    'own': onTheirOwn,
    'hints': withHints,
    'skipped': skipped,
  };
}

/// Remembers how practice went, and the prompts a helper has added. It stays on
/// the device.
class PracticeLog extends ChangeNotifier {
  static const _maxRounds = 200;

  final JsonStore _store;
  List<PracticeRound> _rounds = const [];
  List<PracticePrompt> _own = const [];

  /// Prompt → how often it needed a hint, less how often it didn't.
  Map<String, int> _needsWork = const {};

  PracticeLog([JsonStore? store]) : _store = store ?? JsonStore('aac_practice');

  /// Newest first.
  List<PracticeRound> get rounds => _rounds;
  List<PracticePrompt> get ownPrompts => _own;

  /// Prompts that keep needing hints, most first.
  List<String> get needsWork {
    final entries = [
      for (final entry in _needsWork.entries)
        if (entry.value > 0) entry,
    ]..sort((a, b) => b.value.compareTo(a.value));
    return [for (final entry in entries.take(10)) entry.key];
  }

  Future<void> load() async {
    await _store.load((json) {
      _read(json as Map<String, dynamic>);
      return true;
    });
  }

  void _read(Map<String, dynamic> map) {
    final rounds = [
      for (final round in map['rounds'] as List<dynamic>)
        PracticeRound.fromJson(round as Map<String, dynamic>),
    ];
    final own = [
      for (final prompt in map['own'] as List<dynamic>)
        PracticePrompt.fromJson(prompt as Map<String, dynamic>),
    ];
    final needsWork = {
      for (final MapEntry(:key, :value)
          in (map['needsWork'] as Map<String, dynamic>).entries)
        key: value as int,
    };
    // Only once all of it could be read.
    _rounds = rounds;
    _own = own;
    _needsWork = needsWork;
  }

  Map<String, dynamic> toJson() => {
    'rounds': [for (final round in _rounds) round.toJson()],
    'own': [for (final prompt in _own) prompt.toJson()],
    'needsWork': _needsWork,
  };

  /// Takes over the practice from a backup, in the form [toJson] gives.
  Future<void> replaceAll(Map<String, dynamic> json) async {
    _read(json);
    await _save();
  }

  Future<void> add(PracticeSession session, {DateTime? now}) {
    if (session.results.isEmpty) return Future.value();
    final needsWork = {..._needsWork};
    for (final result in session.results) {
      if (result.prompt.kind == PracticeKind.open) continue;
      final change = result.usedHint || result.skipped ? 1 : -1;
      final score = (needsWork[result.prompt.text] ?? 0) + change;
      needsWork[result.prompt.text] = score.clamp(-2, 5);
    }
    _needsWork = needsWork;
    _rounds = [
      PracticeRound(
        now ?? DateTime.now(),
        session.onTheirOwn,
        session.withHints,
        session.results.where((result) => result.skipped).length,
      ),
      ..._rounds.take(_maxRounds - 1),
    ];
    return _save();
  }

  Future<void> addPrompt(PracticePrompt prompt) {
    _own = [..._own, prompt];
    return _save();
  }

  Future<void> changePrompt(PracticePrompt old, PracticePrompt changed) {
    _own = [
      for (final prompt in _own) identical(prompt, old) ? changed : prompt,
    ];
    return _save();
  }

  Future<void> removePrompt(PracticePrompt prompt) {
    _own = [
      for (final other in _own)
        if (!identical(other, prompt)) other,
    ];
    return _save();
  }

  Future<void> _save() {
    notifyListeners();
    return _store.save(toJson());
  }
}
