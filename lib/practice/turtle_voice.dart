import '../models/settings.dart';

/// American and Korean voices that differ from Android's usual one.
const _likely = [
  'en-us-x-iom-', 'en-us-x-tpd-', 'en-us-x-iol-', //
  'ko-kr-x-koc-', 'ko-kr-x-kod-', 'ko-kr-x-kob-',
];

/// A voice for the turtle that isn't [persons], so it is clear who is talking.
/// Null if there is no other voice that works without internet.
VoiceChoice? turtleVoice(List<VoiceChoice> voices, VoiceChoice? persons) {
  // The online version of a voice is the same speaker.
  String speaker(VoiceChoice voice) =>
      voice.name.replaceAll(RegExp(r'-(local|network)$'), '');
  final others = [
    for (final voice in voices)
      if (!voice.isOnline &&
          (persons == null || speaker(voice) != speaker(persons)))
        voice,
  ];
  for (final start in _likely) {
    for (final voice in others) {
      if (voice.name.toLowerCase().startsWith(start)) return voice;
    }
  }
  // Without knowing which voice the person hears, any other one is a guess that
  // could turn out to be the same.
  if (persons == null) return null;
  final sameAccent = others.where((v) => v.locale == persons.locale);
  return sameAccent.firstOrNull ?? others.firstOrNull;
}
