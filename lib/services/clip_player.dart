import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'media_library.dart';

/// Plays the recordings people add to buttons.
class ClipPlayer {
  static const _longest = Duration(minutes: 2);

  AudioPlayer? _player;
  Completer<bool>? _playing;

  /// Goes up with every request, so an older one can't start late.
  int _turn = 0;

  /// Plays a recording to the end. Returns false if it could not be played or
  /// was stopped.
  Future<bool> play(String name) async {
    final turn = ++_turn;
    await _halt();
    if (turn != _turn) return false;
    final playing = _playing = Completer<bool>();
    try {
      final file = MediaLibrary.instance.mediaFile(name);
      if (!await file.exists()) return false;
      final player = _player ??= AudioPlayer()
        ..onPlayerComplete.listen((_) => _finish(true));
      if (playing.isCompleted) return false;
      await player.play(DeviceFileSource(file.path));
      return await playing.future.timeout(_longest, onTimeout: () => false);
    } catch (e) {
      debugPrint('Playing a recording failed: $e');
      return false;
    }
  }

  Future<void> stop() {
    _turn++;
    return _halt();
  }

  Future<void> _halt() async {
    if (_playing == null) return;
    _finish(false);
    _playing = null;
    try {
      await _player?.stop();
    } catch (e) {
      debugPrint('Stopping a recording failed: $e');
    }
  }

  void _finish(bool completed) {
    final playing = _playing;
    if (playing != null && !playing.isCompleted) playing.complete(completed);
  }

  void dispose() => unawaited(_player?.dispose());
}
