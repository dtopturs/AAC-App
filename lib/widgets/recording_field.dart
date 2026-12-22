import 'dart:async';

import 'package:flutter/material.dart';
import 'package:record/record.dart';

import '../services/clip_player.dart';
import '../services/media_library.dart';
import 'app_colors.dart';
import 'localized.dart';

/// Records someone's voice to use instead of the device's voice.
class RecordingField extends StatefulWidget {
  final String? file;
  final ValueChanged<String?> onChanged;

  const RecordingField({
    super.key,
    required this.file,
    required this.onChanged,
  });

  @override
  State<RecordingField> createState() => RecordingFieldState();
}

class RecordingFieldState extends State<RecordingField>
    with AutomaticKeepAliveClientMixin {
  static const _longest = Duration(seconds: 30);

  final AudioRecorder _recorder = AudioRecorder();
  final ClipPlayer _player = ClipPlayer();
  Timer? _limit;
  String? _recordingTo;

  /// Scrolling must not cut off a recording.
  @override
  bool get wantKeepAlive => _recordingTo != null;

  /// Ends a recording that is still going, and keeps it.
  Future<void> finish() async {
    if (_recordingTo != null) await _stop();
  }

  @override
  void dispose() {
    _limit?.cancel();
    unawaited(_recorder.dispose());
    _player.dispose();
    super.dispose();
  }

  void _tell(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _start() async {
    try {
      await _player.stop();
      if (!await _recorder.hasPermission()) {
        if (mounted) _tell(context.l10n.microphoneNeeded);
        return;
      }
      final file = await MediaLibrary.instance.newRecording();
      await _recorder.start(const RecordConfig(), path: file.path);
      if (!mounted) return;
      _limit = Timer(_longest, _stop);
      setState(() => _recordingTo = file.uri.pathSegments.last);
      updateKeepAlive();
    } catch (e) {
      debugPrint('Recording failed: $e');
      if (mounted) _tell(context.l10n.recordingNotStarted);
    }
  }

  Future<void> _stop() async {
    _limit?.cancel();
    final name = _recordingTo;
    if (name == null) return;
    _recordingTo = null;
    if (mounted) {
      setState(() {});
      updateKeepAlive();
    }
    try {
      await _recorder.stop();
      if (mounted) widget.onChanged(name);
    } catch (e) {
      debugPrint('Saving a recording failed: $e');
      if (mounted) _tell(context.l10n.recordingNotSaved);
    }
  }

  Future<void> _play() async {
    if (!await _player.play(widget.file!) && mounted) {
      _tell(context.l10n.recordingNotPlayed);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final hasRecording = widget.file != null;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (_recordingTo != null)
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.alert),
            onPressed: _stop,
            icon: const Icon(Icons.stop_rounded),
            label: Text(context.l10n.stopRecording),
          )
        else ...[
          OutlinedButton.icon(
            onPressed: _start,
            icon: const Icon(Icons.mic_rounded),
            label: Text(
              hasRecording
                  ? context.l10n.recordAgain
                  : context.l10n.recordVoice,
            ),
          ),
          if (hasRecording) ...[
            OutlinedButton.icon(
              onPressed: _play,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(context.l10n.play),
            ),
            TextButton(
              onPressed: () => widget.onChanged(null),
              child: Text(context.l10n.removeRecording),
            ),
          ],
        ],
      ],
    );
  }
}
