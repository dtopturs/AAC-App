import '../models/aac_models.dart';
import 'clip_player.dart';
import 'speech_service.dart';

/// Says buttons aloud: their recording if they have one, otherwise the device's
/// voice.
class Talker {
  final SpeechService speech;
  final ClipPlayer clips;
  int _turn = 0;

  /// Changes whenever something new is said, or speech is stopped.
  int get turn => _turn;

  Talker(this.speech, this.clips);

  /// Replaces whatever is being said.
  Future<SpeechResult> say(List<AACButton> buttons) async {
    final turn = ++_turn;
    final parts = _parts(buttons);
    if (parts.length > 1 || parts.any((part) => part.clip != null)) {
      await speech.stop();
    }
    await clips.stop();

    var result = SpeechResult.spoken;
    for (final (index, part) in parts.indexed) {
      if (turn != _turn) return SpeechResult.replaced;
      final clip = part.clip;
      if (clip != null && await clips.play(clip)) continue;
      if (turn != _turn) return SpeechResult.replaced;
      // Without a working recording, the word itself is said instead.
      final spoken = await speech.speak(part.text);
      if (spoken == SpeechResult.failed || spoken == SpeechResult.replaced) {
        return spoken;
      }
      result = spoken;
      if (index < parts.length - 1) await speech.finished(part.text);
    }
    return turn == _turn ? result : SpeechResult.replaced;
  }

  Future<void> stop() async {
    _turn++;
    await Future.wait([speech.stop(), clips.stop()]);
  }

  /// Groups neighboring words without recordings, so they are said as one
  /// sentence.
  static List<({String text, String? clip})> _parts(List<AACButton> buttons) {
    final parts = <({String text, String? clip})>[];
    for (final button in buttons) {
      final text = button.spoken.of('en');
      final last = parts.lastOrNull;
      if (button.audioFile == null && last != null && last.clip == null) {
        parts.last = (text: '${last.text} $text', clip: null);
      } else {
        parts.add((text: text, clip: button.audioFile));
      }
    }
    return parts;
  }
}
