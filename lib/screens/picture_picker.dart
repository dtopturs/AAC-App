import 'dart:async';

import 'package:flutter/material.dart';

import '../models/aac_models.dart';
import '../services/media_library.dart';
import '../services/symbol_search.dart';
import '../widgets/app_colors.dart';
import '../widgets/picture_view.dart';

/// Finds an ARASAAC picture. Returns the chosen [PictureRef].
class PicturePicker extends StatefulWidget {
  final String search;

  const PicturePicker({super.key, required this.search});

  @override
  State<PicturePicker> createState() => _PicturePickerState();
}

class _PicturePickerState extends State<PicturePicker> {
  late final TextEditingController _text = TextEditingController(
    text: widget.search,
  );
  SymbolSearch? _search;
  bool _failed = false;
  String? _downloading;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final search = await SymbolSearch.load();
      if (mounted) setState(() => _search = search);
    } catch (e) {
      debugPrint('Loading the picture list failed: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _choose(String id) async {
    if (_downloading != null) return;
    setState(() => _downloading = id);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await MediaLibrary.instance.keepSymbol(id);
      if (!mounted) return;
      Navigator.pop(context, PictureRef(PictureSource.arasaac, id));
    } catch (e) {
      debugPrint('Downloading a picture failed: $e');
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'That picture could not be downloaded. Check the internet '
            'connection, or choose one without a cloud.',
          ),
        ),
      );
      if (mounted) setState(() => _downloading = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final results = _search?.find(_text.text) ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text('Find a picture')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _text,
                autofocus: widget.search.isEmpty,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded),
                  labelText: 'Search in English or Korean',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            Expanded(child: _results(results)),
          ],
        ),
      ),
    );
  }

  Widget _results(List<SymbolEntry> results) {
    if (_search == null) {
      return Center(
        child: _failed
            ? const Text('The picture list could not be opened.')
            : const CircularProgressIndicator(),
      );
    }
    if (results.isEmpty) {
      return Center(
        child: Text(
          _text.text.trim().isEmpty
              ? 'Type a word to see pictures.'
              : 'No pictures found. Try a simpler or similar word.',
          style: const TextStyle(fontSize: 16),
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 140,
        mainAxisExtent: 140,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: results.length,
      itemBuilder: (context, index) => _result(results[index]),
    );
  }

  Widget _result(SymbolEntry entry) {
    final id = entry.id;
    return Semantics(
      button: true,
      child: Material(
        key: ValueKey(id),
        color: AppColors.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => unawaited(_choose(id)),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              spacing: 4,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      PictureView(PictureRef(PictureSource.arasaac, id)),
                      if (_downloading == id)
                        const Center(child: CircularProgressIndicator())
                      else if (!MediaLibrary.instance.hasSymbol(id))
                        const Align(
                          alignment: Alignment.topRight,
                          child: Icon(
                            Icons.cloud_download_outlined,
                            size: 16,
                            semanticLabel: 'Needs internet once',
                          ),
                        ),
                    ],
                  ),
                ),
                Text(
                  entry.english.first,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
