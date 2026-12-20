import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import '../models/aac_models.dart';
import '../models/board_editing.dart';

/// Finds and keeps pictures and recordings that are not part of the boards
/// themselves.
class MediaLibrary {
  /// The one the app uses. Until it is set up, only included pictures work.
  static MediaLibrary instance = MediaLibrary();

  /// Null in the browser, which has no files.
  final Directory? root;

  /// Numbers of the ARASAAC pictures included in the app. Null means unknown,
  /// in which case all are assumed to be.
  final Set<String>? included;

  MediaLibrary({this.root, this.included});

  static Future<MediaLibrary> open(Directory? root) async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    return MediaLibrary(
      root: root,
      included: {
        for (final path in manifest.listAssets())
          if (path.startsWith('assets/symbols/'))
            path.split('/').last.split('.').first,
      },
    );
  }

  /// Whether the user's own photos and recordings can be kept here.
  bool get canKeepFiles => root != null;

  Directory get _symbols => Directory('${root!.path}/symbols');
  Directory get _media => Directory('${root!.path}/media');

  File _symbolFile(String id) => File('${_symbols.path}/$id.png');

  /// A photo or recording.
  File mediaFile(String name) => File('${_media.path}/$name');

  static String symbolUrl(String id) =>
      'https://static.arasaac.org/pictograms/$id/${id}_300.png';

  /// Whether the ARASAAC picture can be shown without internet.
  bool hasSymbol(String id) =>
      (included?.contains(id) ?? true) ||
      (root != null && _symbolFile(id).existsSync());

  /// Whether boards may use the ARASAAC picture. A browser keeps no pictures, so
  /// there it always comes from the internet.
  bool canShowSymbol(String id) => root == null || hasSymbol(id);

  ImageProvider imageFor(PictureRef picture) {
    final id = picture.id;
    switch (picture.source) {
      case PictureSource.asset:
        return AssetImage(id);
      case PictureSource.photo:
        return root == null
            ? const AssetImage('missing')
            : FileImage(mediaFile(id));
      case PictureSource.arasaac:
        if (included?.contains(id) ?? true) {
          return AssetImage('assets/symbols/$id.png');
        }
        if (hasSymbol(id)) return FileImage(_symbolFile(id));
        return NetworkImage(symbolUrl(id));
    }
  }

  /// Downloads an ARASAAC picture so it also works offline from now on.
  Future<void> keepSymbol(String id) async {
    if (root == null || hasSymbol(id)) return;
    final response = await http
        .get(Uri.parse(symbolUrl(id)))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw HttpException('Picture $id: HTTP ${response.statusCode}');
    }
    await _symbols.create(recursive: true);
    await _write(_symbolFile(id), response.bodyBytes);
  }

  /// Copies a photo in, and returns the name to find it by.
  Future<String> keepPhoto(Uint8List bytes) async {
    final name = '${newId('photo')}.jpg';
    await _media.create(recursive: true);
    await _write(mediaFile(name), bytes);
    return name;
  }

  /// Where to put a new recording.
  Future<File> newRecording() async {
    await _media.create(recursive: true);
    return mediaFile('${newId('recording')}.m4a');
  }

  Future<Map<String, Uint8List>> allMedia() => _readAll(_media);
  Future<Map<String, Uint8List>> allSymbols() => _readAll(_symbols);

  Future<Map<String, Uint8List>> _readAll(Directory folder) async => {
    if (await folder.exists())
      await for (final file in folder.list())
        if (file is File && !file.path.endsWith('.tmp'))
          file.uri.pathSegments.last: await file.readAsBytes(),
  };

  /// Adds files from a backup. Ones that are already here stay as they are.
  Future<void> addFiles(
    Map<String, Uint8List> media,
    Map<String, Uint8List> symbols,
  ) async {
    for (final (folder, files) in [(_media, media), (_symbols, symbols)]) {
      await folder.create(recursive: true);
      for (final MapEntry(key: name, value: bytes) in files.entries) {
        final file = File('${folder.path}/$name');
        if (!await file.exists()) await _write(file, bytes);
      }
    }
  }

  Future<void> _write(File file, Uint8List bytes) async {
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsBytes(bytes, flush: true);
    await temporary.rename(file.path);
  }
}
