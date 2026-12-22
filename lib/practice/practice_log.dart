import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/aac_models.dart';
import '../services/json_store.dart';
import 'practice_prompts.dart';
import 'practice_rewards.dart';
import 'practice_session.dart';

/// One finished round.
class PracticeRound {
  final DateTime time;
  final int onTheirOwn;
  final int withHints;
  final int skipped;

  /// What the round was about. Empty for rounds saved by earlier versions.
  final String title;

  /// What was said, so a helper can talk about it later.
  final List<String> words;

  const PracticeRound(
    this.time,
    this.onTheirOwn,
    this.withHints,
    this.skipped, {
    this.title = '',
    this.words = const [],
  });

  factory PracticeRound.fromJson(Map<String, dynamic> json) => PracticeRound(
    DateTime.fromMillisecondsSinceEpoch(json['time'] as int),
    json['own'] as int,
    json['hints'] as int,
    json['skipped'] as int,
    title: json['title'] as String? ?? '',
    words: [...(json['words'] as List<dynamic>? ?? const []).cast<String>()],
  );

  Map<String, dynamic> toJson() => {
    'time': time.millisecondsSinceEpoch,
    'own': onTheirOwn,
    'hints': withHints,
    'skipped': skipped,
    'title': title,
    'words': words,
  };
}

/// Remembers how practice went, what was earned, and the questions a helper has
/// added. It stays on the device.
class PracticeLog extends ChangeNotifier {
  static const _maxRounds = 200;
  static const _maxRecent = 40;
  static const _maxFavorites = 12;
  static const _maxPostcards = 60;
  static const _choices = 3;

  final JsonStore _store;
  List<PracticeRound> _rounds = const [];
  List<PracticePrompt> _own = const [];
  List<String> _recent = const [];

  /// Word → how often it was said.
  Map<String, int> _words = const {};
  List<Postcard> _postcards = const [];
  Set<TurtleItem> _owned = const {};
  Set<TurtleItem> _wearing = const {};

  PracticeLog([JsonStore? store]) : _store = store ?? JsonStore('aac_practice');

  /// Newest first.
  List<PracticeRound> get rounds => _rounds;
  List<PracticePrompt> get ownPrompts => _own;

  /// Steps that came up lately, oldest first, so others can go first.
  List<String> get recent => _recent;

  /// The words chosen most, most used first.
  List<MapEntry<String, int>> get favoriteWords {
    final entries = _words.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    return entries.take(_maxFavorites).toList();
  }

  /// Newest first.
  List<Postcard> get postcards => _postcards;
  Set<TurtleItem> get owned => _owned;
  Set<TurtleItem> get wearing => _wearing;

  Future<void> load() async {
    await _store.load((json) {
      _read(json as Map<String, dynamic>);
      return true;
    });
  }

  /// Anything missing is empty, as earlier versions saved less.
  void _read(Map<String, dynamic> map) {
    List<dynamic> list(String key) => map[key] as List<dynamic>? ?? const [];
    final rounds = [
      for (final round in list('rounds'))
        PracticeRound.fromJson(round as Map<String, dynamic>),
    ];
    final own = [
      for (final prompt in list('own'))
        PracticePrompt.fromJson(prompt as Map<String, dynamic>),
    ];
    final recent = [...list('recent').cast<String>()];
    final words = {
      for (final MapEntry(:key, :value)
          in (map['words'] as Map<String, dynamic>? ?? const {}).entries)
        key: value as int,
    };
    final postcards = [
      for (final card in list('postcards'))
        _postcard(card as Map<String, dynamic>),
    ];
    // Names from a newer version are left out.
    final items = TurtleItem.values.asNameMap();
    final owned = {for (final name in list('owned')) ?items[name]};
    var wearing = <TurtleItem>{};
    for (final name in list('wearing')) {
      final item = items[name];
      if (owned.contains(item)) wearing = _putOn(wearing, item!);
    }
    // Only once all of it could be read.
    _rounds = rounds;
    _own = own;
    _recent = recent;
    _words = words;
    _postcards = postcards;
    _owned = owned;
    _wearing = wearing;
  }

  /// A picture from a source this version doesn't know is left off, rather
  /// than losing everything.
  static Postcard _postcard(Map<String, dynamic> json) {
    final sources = PictureSource.values.asNameMap();
    return Postcard.fromJson({
      ...json,
      'words': [
        for (final word in json['words'] as List<dynamic>)
          {
            ...word as Map<String, dynamic>,
            if (!sources.containsKey((word['picture'] as Map?)?['source']))
              'picture': null,
          },
      ],
    });
  }

  Map<String, dynamic> toJson() => {
    'rounds': [for (final round in _rounds) round.toJson()],
    'own': [for (final prompt in _own) prompt.toJson()],
    'recent': _recent,
    'words': _words,
    'postcards': [for (final card in _postcards) card.toJson()],
    'owned': [for (final item in _owned) item.name],
    'wearing': [for (final item in _wearing) item.name],
    // Earlier versions of the app can't open a backup without it.
    'needsWork': const <String, Object>{},
  };

  /// Takes over the practice from a backup, in the form [toJson] gives.
  Future<void> replaceAll(Map<String, dynamic> json) async {
    _read(json);
    await _save();
  }

  /// Keeps everything a round brings, saved together so none of it can be kept
  /// without the rest.
  Future<void> add(
    PracticeSession session, {
    Postcard? postcard,
    DateTime? now,
  }) {
    if (session.results.isEmpty) return Future.value();
    var onTheirOwn = 0, withHints = 0, skipped = 0;
    final said = <String>[];
    final recent = [..._recent];
    final words = {..._words};
    for (final result in session.results) {
      recent
        ..remove(result.step.id)
        ..add(result.step.id);
      if (result.skipped) {
        skipped++;
        continue;
      }
      result.help > 0 ? withHints++ : onTheirOwn++;
      said.add(result.said);
      final word = result.word?.label.en;
      if (word != null) words[word] = (words[word] ?? 0) + 1;
    }
    _rounds = [
      PracticeRound(
        now ?? DateTime.now(),
        onTheirOwn,
        withHints,
        skipped,
        title:
            session.trip?.title ?? session.kind?.title ?? 'A bit of everything',
        words: said,
      ),
      ..._rounds.take(_maxRounds - 1),
    ];
    _recent = recent.sublist(max(0, recent.length - _maxRecent));
    _words = words;
    if (postcard != null) {
      _postcards = [postcard, ..._postcards.take(_maxPostcards - 1)];
    }
    return _save();
  }

  /// Gives the turtle something new, and puts it on straight away.
  Future<void> own(TurtleItem item) {
    _owned = {..._owned, item};
    _wearing = _putOn(_wearing, item);
    return _save();
  }

  /// Puts on or takes off something already owned.
  Future<void> toggle(TurtleItem item) {
    if (!_owned.contains(item)) return Future.value();
    _wearing = _wearing.contains(item)
        ? ({..._wearing}..remove(item))
        : _putOn(_wearing, item);
    return _save();
  }

  static Set<TurtleItem> _putOn(Set<TurtleItem> wearing, TurtleItem item) => {
    for (final other in wearing)
      if (other.spot != item.spot) other,
    item,
  };

  /// A few things to pick from: new ones where there are any, and in different
  /// spots where possible.
  List<TurtleItem> choices(Random random) {
    final chosen = <TurtleItem>[];
    for (final owned in [false, true]) {
      final items = [
        for (final item in TurtleItem.values)
          if (_owned.contains(item) == owned) item,
      ]..shuffle(random);
      for (final item in items) {
        if (chosen.length < _choices &&
            chosen.every((other) => other.spot != item.spot)) {
          chosen.add(item);
        }
      }
      for (final item in items) {
        if (chosen.length < _choices && !chosen.contains(item)) {
          chosen.add(item);
        }
      }
    }
    return chosen;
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
