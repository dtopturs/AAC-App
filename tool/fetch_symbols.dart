// Builds the starter vocabulary from the word lists in this folder.
//
//   dart run tool/fetch_symbols.dart
//
// 1. Suggests an ARASAAC picture for every word whose `arasaac` column is
//    empty, and writes the suggestion into the list. Put a different number
//    there to change a picture, or "-" for a tile with no picture.
// 2. Downloads the pictures that are missing into assets/symbols.
// 3. Writes assets/vocab/starter.json.
// 4. Writes assets/vocab/symbols.json, the list the app searches for pictures.
// 5. Writes build/picture_review.html, for checking the pictures by eye.
//
// Pictures are by Sergio Palao for ARASAAC (https://arasaac.org), owned by the
// Government of Aragon, under CC BY-NC-SA: non-commercial use only.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_application_1/models/aac_models.dart';

const _wordLists = ['tool/starter_home.csv', 'tool/starter_words.csv'];
const _columns = 10;
const _rows = 8;

/// Folders are one row shorter, to make room for the core words above them.
const _folderRows = 7;

/// The core words that stay visible in every folder. All are on the home page.
const _coreWords = [
  'I', 'you', 'want', 'like', "don't", 'help', 'more', 'stop', 'yes', 'no', //
];
const _noPicture = '-';

final _http = HttpClient()..maxConnectionsPerHost = 6;

Future<void> main() async {
  final symbols = await _loadSymbols();
  final pages = _readCsv('tool/starter_pages.csv');
  final words = <Map<String, String>>[];

  for (final path in _wordLists) {
    final rows = _readCsv(path);
    for (final row in rows) {
      if (row['arasaac']!.isEmpty) {
        row['arasaac'] =
            symbols.suggest(_searchFor(row), row['type']!).firstOrNull ??
            _noPicture;
      }
    }
    _writeCsv(path, rows);
    words.addAll(rows);
  }
  for (final page in pages) {
    final icon = page['icon']!;
    page['arasaac'] = int.tryParse(icon) != null
        ? icon
        : symbols.suggest(icon, 'noun').firstOrNull ?? _noPicture;
  }

  final vocabulary = _buildVocabulary(pages, words);
  File('assets/vocab/starter.json')
      .writeAsStringSync(jsonEncode(vocabulary.toJson()));

  await _syncPictures({
    for (final row in [...words, ...pages])
      if (row['arasaac'] != _noPicture && row['id'] != 'home') row['arasaac']!,
  });
  await _writeSearchList();
  _writeReviewPage(pages, words, symbols);

  final missing = words.where((row) => row['arasaac'] == _noPicture);
  stdout.writeln(
    '${words.length} words on ${pages.length} pages. No picture: '
    '${missing.map((row) => row['word']).join(', ')}',
  );
  _http.close();
}

String _searchFor(Map<String, String> row) =>
    row['search']!.isEmpty ? row['word']! : row['search']!;

// ── Choosing pictures ───────────────────────────────────────────────────────

class _Symbols {
  final Map<String, List<({String id, int score})>> _byKeyword = {};

  _Symbols(List<dynamic> pictograms) {
    for (final pictogram in pictograms.cast<Map<String, dynamic>>()) {
      final keywords = pictogram['keywords'] as List<dynamic>;
      for (final (index, keyword) in keywords.indexed) {
        for (final name in {keyword['keyword'], keyword['plural']}) {
          if (name is! String) continue;
          // A picture's first keyword is what it mainly shows.
          var score = index == 0 ? 4 : 0;
          if (pictogram['aac'] == true) score += 3;
          if (pictogram['schematic'] == true) score -= 2;
          if (pictogram['violence'] == true) score -= 2;
          if (name != keyword['keyword']) score -= 1;
          score += _types[keyword['type']] == null ? 0 : 1;
          (_byKeyword[name.toLowerCase()] ??= []).add((
            id: '${pictogram['_id']}',
            score: score * 10 + (keyword['type'] as int? ?? 0),
          ));
        }
      }
    }
  }

  /// ARASAAC's numbers for kinds of words.
  static const _types = {
    2: {'noun'},
    3: {'verb'},
    4: {'adjective', 'adverb'},
    5: {'social'},
  };

  /// Picture ids for [search], most likely first.
  List<String> suggest(String search, String wordType) {
    final matches = [...?_byKeyword[search.toLowerCase()]];
    int rank(({String id, int score}) match) {
      final fits = _types[match.score % 10]?.contains(wordType) ?? false;
      return match.score ~/ 10 + (fits ? 5 : 0);
    }

    final order = {for (final (i, match) in matches.indexed) match: i};
    matches.sort((a, b) {
      final byRank = rank(b).compareTo(rank(a));
      return byRank != 0 ? byRank : order[a]!.compareTo(order[b]!);
    });
    return {for (final match in matches) match.id}.toList();
  }
}

Future<_Symbols> _loadSymbols() async => _Symbols(await _loadPictograms('en'));

Future<List<Map<String, dynamic>>> _loadPictograms(String language) async {
  final cache = File('build/arasaac_$language.json');
  if (!cache.existsSync()) {
    cache.parent.createSync(recursive: true);
    cache.writeAsBytesSync(
      await _download('https://api.arasaac.org/v1/pictograms/all/$language'),
    );
  }
  return (jsonDecode(cache.readAsStringSync()) as List<dynamic>)
      .cast<Map<String, dynamic>>();
}

// ── Building the vocabulary ─────────────────────────────────────────────────

Vocabulary _buildVocabulary(
  List<Map<String, String>> pages,
  List<Map<String, String>> words,
) {
  PictureRef? picture(Map<String, String> row) => row['arasaac'] == _noPicture
      ? null
      : PictureRef(PictureSource.arasaac, row['arasaac']!);

  BoardPage build(Map<String, String> page) {
    final id = page['id']!;
    final folders = [
      for (final child in pages)
        if (child['parent'] == id)
          AACButton(
            id: '$id/folder-${child['id']}',
            label: LocalizedText(child['name']!, ko: _korean(child)),
            picture: picture(child),
            action: ButtonAction.openFolder,
            targetPageId: child['id'],
          ),
    ];
    final spoken = [
      for (final row in words)
        if (row['page'] == id)
          AACButton(
            id: '$id/${_slug(row['word']!)}',
            label: LocalizedText(row['word']!, ko: _korean(row)),
            speech: _speech(row),
            picture: picture(row),
            wordType: WordType.values.byName(row['type']!),
          ),
    ];
    // Core words keep their places on the home page, with folders below them.
    // Inside folders, sub-folders come first so adding words never moves them.
    final buttons = id == 'home'
        ? [...spoken, ...folders]
        : [...folders, ...spoken];
    final byId = {for (final button in buttons) button.id: button};
    if (byId.length != buttons.length) {
      throw StateError('Page $id has two buttons with the same id');
    }
    if (buttons.length > _rows * _columns) {
      throw StateError('Page $id has ${buttons.length} buttons; 80 fit');
    }
    final fitsInFolder = buttons.length <= _folderRows * _columns;
    return BoardPage(
      id: id,
      name: LocalizedText(page['name']!, ko: _korean(page)),
      rows: id != 'home' && fitsInFolder ? _folderRows : _rows,
      columns: _columns,
      slots: [
        for (var row = 0; row < _rows; row++)
          [
            for (var column = 0; column < _columns; column++)
              buttons.elementAtOrNull(row * _columns + column)?.id,
          ],
      ],
      buttons: byId,
    );
  }

  return Vocabulary(
    homePageId: 'home',
    frozenRow: [for (final word in _coreWords) 'home/${_slug(word)}'],
    pages: {for (final page in pages) page['id']!: build(page)},
  );
}

String? _korean(Map<String, String> row) =>
    row['korean']!.isEmpty ? null : row['korean'];

/// What a button says, if either language differs from its label.
LocalizedText? _speech(Map<String, String> row) {
  final english = row['say']!;
  final korean = row['korean_say']!;
  return english.isEmpty && korean.isEmpty
      ? null
      : LocalizedText(
          english.isEmpty ? row['word']! : english,
          ko: korean.isEmpty ? null : korean,
        );
}

String _slug(String word) => word
    .toLowerCase()
    .replaceAll(RegExp("['’]"), '')
    .replaceAll(RegExp('[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'^-|-$'), '');

// ── Downloading ─────────────────────────────────────────────────────────────

Future<void> _syncPictures(Set<String> ids) async {
  final folder = Directory('assets/symbols')..createSync(recursive: true);
  for (final file in folder.listSync().whereType<File>()) {
    final name = file.uri.pathSegments.last;
    if (name.endsWith('.png') && !ids.contains(name.split('.').first)) {
      file.deleteSync();
    }
  }
  final waiting = [
    for (final id in ids)
      if (!File('${folder.path}/$id.png').existsSync()) id,
  ];
  stdout.writeln('Downloading ${waiting.length} of ${ids.length} pictures...');
  Future<void> worker() async {
    while (waiting.isNotEmpty) {
      final id = waiting.removeLast();
      final bytes = await _download(
        'https://static.arasaac.org/pictograms/$id/${id}_300.png',
      );
      File('${folder.path}/$id.png').writeAsBytesSync(bytes);
    }
  }

  await Future.wait([for (var i = 0; i < 6; i++) worker()]);
}

Future<List<int>> _download(String url) async {
  for (var attempt = 1; ; attempt++) {
    try {
      final response = await (await _http.getUrl(Uri.parse(url))).close();
      final bytes = [for (final part in await response.toList()) ...part];
      if (response.statusCode == 200) return bytes;
      throw HttpException('HTTP ${response.statusCode}', uri: Uri.parse(url));
    } on IOException {
      if (attempt == 3) rethrow;
      await Future<void>.delayed(Duration(seconds: attempt));
    }
  }
}

/// One entry per picture: its number, English words, then Korean words.
Future<void> _writeSearchList() async {
  final korean = {
    for (final pictogram in await _loadPictograms('ko'))
      pictogram['_id']: _keywords(pictogram),
  };
  File('assets/vocab/symbols.json').writeAsStringSync(
    jsonEncode([
      for (final pictogram in await _loadPictograms('en'))
        if (_keywords(pictogram).isNotEmpty)
          [
            pictogram['_id'],
            _keywords(pictogram).join('|'),
            (korean[pictogram['_id']] ?? const {}).join('|'),
          ],
    ]),
  );
}

Set<String> _keywords(Map<String, dynamic> pictogram) => {
  for (final keyword in pictogram['keywords'] as List<dynamic>)
    if (keyword['keyword'] case final String word when word.trim().isNotEmpty)
      word.trim().replaceAll('|', ' '),
};

// ── Review page ─────────────────────────────────────────────────────────────

void _writeReviewPage(
  List<Map<String, String>> pages,
  List<Map<String, String>> words,
  _Symbols symbols,
) {
  final data = [
    for (final page in pages)
      {
        'id': page['id'],
        'name': page['name'],
        'words': [
          for (final row in words)
            if (row['page'] == page['id'])
              {
                'word': row['word'],
                'type': row['type'],
                'picture': row['arasaac'],
                'search': _searchFor(row),
                'others': symbols
                    .suggest(_searchFor(row), row['type']!)
                    .take(12)
                    .toList(),
              },
        ],
      },
  ];
  final template = File('tool/picture_review.html').readAsStringSync();
  File('build/picture_review.html').writeAsStringSync(
    template.replaceFirst(
      '/*DATA*/[]',
      jsonEncode(data).replaceAll('<', r'\u003c'),
    ),
  );
}

// ── CSV ─────────────────────────────────────────────────────────────────────

List<Map<String, String>> _readCsv(String path) {
  final lines = const LineSplitter()
      .convert(File(path).readAsStringSync())
      .where((line) => line.trim().isNotEmpty)
      .map(_splitCsvLine)
      .toList();
  final header = lines.first;
  return [
    for (final (index, line) in lines.skip(1).indexed)
      if (line.length == header.length)
        Map.fromIterables(header, line)
      else
        throw FormatException(
          '$path, row ${index + 2}: expected ${header.length} columns',
        ),
  ];
}

List<String> _splitCsvLine(String line) {
  final fields = <String>[];
  final field = StringBuffer();
  var quoted = false;
  for (var i = 0; i < line.length; i++) {
    final char = line[i];
    if (char == '"' && quoted && i + 1 < line.length && line[i + 1] == '"') {
      field.write('"');
      i++;
    } else if (char == '"') {
      quoted = !quoted;
    } else if (char == ',' && !quoted) {
      fields.add(field.toString());
      field.clear();
    } else {
      field.write(char);
    }
  }
  return fields..add(field.toString());
}

void _writeCsv(String path, List<Map<String, String>> rows) {
  String quote(String field) => field.contains(RegExp('[",]'))
      ? '"${field.replaceAll('"', '""')}"'
      : field;
  File(path).writeAsStringSync(
    [
      rows.first.keys.join(','),
      for (final row in rows) row.values.map(quote).join(','),
      '',
    ].join('\n'),
  );
}
