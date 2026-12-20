import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Plays a loud chime to get someone's attention.
class AlertService {
  AudioPlayer? _player;
  Future<AudioPlayer>? _opening;

  /// Goes up with every press, so an older press can't undo a newer one.
  int _turn = 0;
  final ValueNotifier<bool> _playing = ValueNotifier(false);

  ValueListenable<bool> get playing => _playing;

  /// Returns false if the sound could not be played.
  Future<bool> play() async {
    final turn = ++_turn;
    _playing.value = true;
    try {
      final player = _player ??= await (_opening ??= _open());
      await player.stop();
      if (turn != _turn) return true;
      await player.play(AssetSource('sounds/alert.wav'), volume: 1);
      // Stopped while the sound was loading.
      if (turn != _turn && !_playing.value) await player.stop();
      return true;
    } catch (e) {
      debugPrint('Playing the alert failed: $e');
      _opening = null;
      if (turn == _turn) _playing.value = false;
      return false;
    }
  }

  Future<void> stop() async {
    _turn++;
    _playing.value = false;
    try {
      await _player?.stop();
    } catch (e) {
      debugPrint('Stopping the alert failed: $e');
    }
  }

  Future<AudioPlayer> _open() async {
    final player = AudioPlayer();
    player.onPlayerComplete.listen((_) => _playing.value = false);
    // Counts as an alarm, so it is heard even when media is turned down. It
    // doesn't ask for audio focus, because then Android could refuse to play it
    // without saying so, for example during a call.
    await player.setAudioContext(
      AudioContext(
        android: const AudioContextAndroid(
          usageType: AndroidUsageType.alarm,
          contentType: AndroidContentType.sonification,
          audioFocus: AndroidAudioFocus.none,
        ),
      ),
    );
    return player;
  }

  void dispose() {
    unawaited(_player?.dispose());
    _playing.dispose();
  }
}
