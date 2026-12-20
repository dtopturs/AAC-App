import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Plays a loud chime to get someone's attention.
class AlertService {
  AudioPlayer? _player;
  final ValueNotifier<bool> _playing = ValueNotifier(false);

  ValueListenable<bool> get playing => _playing;

  /// Returns false if the sound could not be played.
  Future<bool> play() async {
    _playing.value = true;
    try {
      final player = _player ??= await _open();
      await player.stop();
      await player.play(AssetSource('sounds/alert.wav'), volume: 1);
      return true;
    } catch (e) {
      debugPrint('Playing the alert failed: $e');
      _playing.value = false;
      return false;
    }
  }

  Future<void> stop() async {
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
    // Counts as an alarm, so it is heard even when media is turned down.
    await player.setAudioContext(
      AudioContext(
        android: const AudioContextAndroid(
          usageType: AndroidUsageType.alarm,
          contentType: AndroidContentType.sonification,
          audioFocus: AndroidAudioFocus.gainTransient,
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
