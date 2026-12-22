import '../models/aac_models.dart';
import '../models/settings.dart';
import 'clip_player.dart';
import 'speech_service.dart';

/// Something to say, or a recording of it.
typedef _Part = ({String text, String english, String? clip});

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
      final spoken = await speech.speak(part.text, english: part.english);
      if (spoken == SpeechResult.failed || spoken == SpeechResult.replaced) {
        return spoken;
      }
      result = spoken;
      if (index < parts.length - 1) await speech.finished(part.text);
    }
    return turn == _turn ? result : SpeechResult.replaced;
  }

  /// Says something that is on no button, for example in the turtle's voice.
  /// Replaces whatever is being said.
  Future<SpeechResult> sayText(String text, {VoiceChoice? as}) async {
    final turn = ++_turn;
    await clips.stop();
    if (turn != _turn) return SpeechResult.replaced;
    final result = await speech.speak(text, as: as);
    return turn == _turn ? result : SpeechResult.replaced;
  }

  /// Waits until [buttons], which are being said by [saying], have been heard.
  /// False if something else was said since, or speech was stopped.
  Future<bool> hasBeenHeard(
    List<AACButton> buttons,
    Future<void>? saying,
  ) async {
    final turn = _turn;
    await saying;
    if (turn != _turn) return false;
    await speech.finished(
      buttons.map((button) => button.spoken.of(speech.language.code)).join(' '),
    );
    return turn == _turn;
  }

  Future<void> stop() async {
    _turn++;
    await Future.wait([speech.stop(), clips.stop()]);
  }

  /// Groups neighboring words without recordings, so they are said as one
  /// sentence.
  List<_Part> _parts(List<AACButton> buttons) {
    final parts = <_Part>[];
    for (final button in buttons) {
      final text = button.spoken.of(speech.language.code);
      final english = button.spoken.en;
      final last = parts.lastOrNull;
      if (button.audioFile == null && last != null && last.clip == null) {
        parts.last = (
          text: '${last.text} $text',
          english: '${last.english} $english',
          clip: null,
        );
      } else {
        parts.add((text: text, english: english, clip: button.audioFile));
      }
    }
    return parts;
  }
}
