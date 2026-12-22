import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../services/backup.dart';

/// What the backup settings need from the rest of the app.
abstract interface class BackupSource {
  Future<BackupContents> collect();

  /// Replaces the boards and phrases. The boards can be undone.
  Future<void> restore(BackupContents contents);

  Future<List<EarlierVersion>> earlierVersions();
}

/// Saving everything to one file, and getting it back.
class BackupSection extends StatefulWidget {
  final BackupSource source;

  const BackupSection({super.key, required this.source});

  @override
  State<BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends State<BackupSection> {
  bool _busy = false;

  Future<void> _run(String failure, Future<String?> Function() work) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    String? message;
    try {
      message = await work();
    } catch (e) {
      debugPrint('$failure $e');
      message = failure;
    }
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _save() => _run('The backup could not be made.', () async {
    final contents = await widget.source.collect();
    final bytes = await compute(_encode, contents);
    final now = DateTime.now();
    String two(int number) => number.toString().padLeft(2, '0');
    final name = 'aac-backup-${now.year}-${two(now.month)}-${two(now.day)}.zip';
    final file = File('${(await getTemporaryDirectory()).path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: 'application/zip')]),
    );
    return null;
  });

  Future<void> _open() =>
      _run('That file is not a backup of this app, or is damaged.', () async {
        final file = await openFile(
          acceptedTypeGroups: const [
            XTypeGroup(
              label: 'Backups',
              extensions: ['zip'],
              mimeTypes: ['application/zip', 'application/octet-stream'],
            ),
          ],
        );
        if (file == null) return null;
        final contents = await compute(_decode, await file.readAsBytes());
        return _restore(contents);
      });

  Future<void>
  _earlier() => _run('That version could not be opened.', () async {
    final versions = await widget.source.earlierVersions();
    if (!mounted) return null;
    if (versions.isEmpty) return 'There are no earlier versions yet.';
    final words = MaterialLocalizations.of(context);
    final chosen = await showDialog<EarlierVersion>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Go back to'),
        children: [
          for (final version in versions)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, version),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  '${words.formatFullDate(version.time)}, '
                  '${words.formatTimeOfDay(TimeOfDay.fromDateTime(version.time))}',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
        ],
      ),
    );
    return chosen == null ? null : _restore(await chosen.read());
  });

  Future<String?> _restore(BackupContents contents) async {
    if (!mounted) return null;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Replace everything?'),
        content: Text(
          'The boards and phrases on this device are replaced by this version, '
          'with ${contents.vocabulary.pages.length} pages of words and '
          '${contents.phrases.length} saved '
          '${contents.phrases.length == 1 ? "phrase" : "phrases"}. The boards and '
          'phrases you have now are kept under "Earlier versions".'
          '${contents.settings == null ? "" : " Settings and practice are replaced too."}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Replace'),
          ),
        ],
      ),
    );
    if (confirmed != true) return null;
    try {
      await widget.source.restore(contents);
    } catch (e) {
      debugPrint('Restoring failed: $e');
      return 'It could not be saved, so nothing was replaced. The device may be '
          'full.';
    }
    return 'Done. The boards and phrases were replaced.';
  }

  static Uint8List _encode(BackupContents contents) => contents.toBytes();
  static BackupContents _decode(Uint8List bytes) =>
      BackupContents.fromBytes(bytes);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          enabled: !_busy,
          title: const Text('Save a backup'),
          subtitle: const Text(
            'Makes one file with your boards, phrases, photos, recordings, '
            'settings and practice. Keep it somewhere safe and private.',
          ),
          trailing: const Icon(Icons.save_alt_rounded),
          onTap: _save,
        ),
        ListTile(
          enabled: !_busy,
          title: const Text('Open a backup'),
          trailing: const Icon(Icons.upload_file_rounded),
          onTap: _open,
        ),
        ListTile(
          enabled: !_busy,
          title: const Text('Earlier versions'),
          subtitle: const Text('Copies are kept automatically on this device.'),
          trailing: const Icon(Icons.history_rounded),
          onTap: _earlier,
        ),
        if (_busy) const LinearProgressIndicator(),
      ],
    );
  }
}
