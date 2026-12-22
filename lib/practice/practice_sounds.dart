import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// The two quiet sounds of practice. Practice goes on just as well without
/// them, so a sound that can't be played is only noted in the log.
class PracticeSounds {
  static const _volume = 0.35;

  AudioPlayer? _player;
  Future<void>? _ready;

  /// Goes up with every sound, so an older one can't play over a newer one.
  int _turn = 0;
  bool _disposed = false;

  /// Tests have no sound. The player would report that as an error of its own,
  /// which can't be caught here.
  static final bool _silent = Platform.environment.containsKey('FLUTTER_TEST');

  /// For a picture that lands in its place.
  Future<void> pop() => _play('practice_pop.wav');

  /// For the end of a round.
  Future<void> done() => _play('practice_done.wav');

  Future<void> _play(String file) async {
    if (_disposed || _silent) return;
    final turn = ++_turn;
    try {
      final player = _player ??= AudioPlayer();
      await (_ready ??= player.setAudioContext(_context));
      if (turn != _turn) return;
      await player.stop();
      if (turn != _turn) return;
      await player.play(AssetSource('sounds/$file'), volume: _volume);
    } catch (e) {
      debugPrint('Playing $file failed: $e');
      // The next sound tries again with a new player.
      if (turn == _turn) {
        unawaited(_close());
        _ready = null;
      }
    }
  }

  /// Plays next to the voice and other apps, and never interrupts them.
  static final _context = AudioContext(
    android: const AudioContextAndroid(
      usageType: AndroidUsageType.media,
      contentType: AndroidContentType.sonification,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(options: const {AVAudioSessionOptions.mixWithOthers}),
  );

  void dispose() {
    _disposed = true;
    _turn++;
    unawaited(_close());
  }

  Future<void> _close() async {
    final player = _player;
    _player = null;
    try {
      await player?.dispose();
    } catch (e) {
      debugPrint('Closing the practice sounds failed: $e');
    }
  }
}
