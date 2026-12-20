import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One picture that can be found.
class SymbolEntry {
  final String id;
  final List<String> english;
  final List<String> korean;

  const SymbolEntry(this.id, this.english, this.korean);
}

/// Finds ARASAAC pictures by English or Korean words, without internet.
class SymbolSearch {
  final List<SymbolEntry> _entries;

  const SymbolSearch(this._entries);

  static Future<SymbolSearch>? _loading;

  /// Loaded once, the first time it is needed.
  static Future<SymbolSearch> load() => _loading ??= rootBundle
      .loadString('assets/vocab/symbols.json')
      .then((text) => compute(parse, text));

  static SymbolSearch parse(String text) => SymbolSearch([
    for (final entry in jsonDecode(text) as List<dynamic>)
      SymbolEntry(
        '${entry[0]}',
        (entry[1] as String).split('|'),
        (entry[2] as String).isEmpty
            ? const []
            : (entry[2] as String).split('|'),
      ),
  ]);

  /// Best matches first: the exact word, then words starting with it, then
  /// phrases containing a word that starts with it.
  List<SymbolEntry> find(String text, {int limit = 60}) {
    final query = text.trim().toLowerCase();
    if (query.isEmpty) return const [];
    final ranked = List.generate(4, (_) => <SymbolEntry>[]);
    for (final entry in _entries) {
      var best = 9;
      for (final (index, word) in [...entry.english, ...entry.korean].indexed) {
        final name = word.toLowerCase();
        final rank = name == query
            ? (index == 0 ? 0 : 1)
            : name.startsWith(query)
            ? 2
            : name.split(' ').any((part) => part.startsWith(query))
            ? 3
            : 9;
        if (rank < best) best = rank;
      }
      if (best < ranked.length) ranked[best].add(entry);
    }
    return ranked.expand((entries) => entries).take(limit).toList();
  }
}
