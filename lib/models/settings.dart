import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'aac_models.dart';

/// One of the device's voices.
class VoiceChoice {
  final String name;
  final String locale;

  const VoiceChoice(this.name, this.locale);

  /// Whether what it says is sent over the internet. Google's voices end in
  /// "-network" or "-local", and otherwise share their names.
  bool get isOnline => name.endsWith('-network');

  @override
  bool operator ==(Object other) =>
      other is VoiceChoice && other.name == name && other.locale == locale;

  @override
  int get hashCode => Object.hash(name, locale);
}

/// Keeps settings and editing from being opened by accident. The digits
/// themselves are never stored.
class Passcode {
  static const length = 4;

  final String _salt;
  final String _hash;

  const Passcode._(this._salt, this._hash);

  factory Passcode(String digits) {
    final random = Random.secure();
    final salt = base64Encode([
      for (var i = 0; i < 16; i++) random.nextInt(256),
    ]);
    return Passcode._(salt, _digest(salt, digits));
  }

  bool matches(String digits) => _digest(_salt, digits) == _hash;

  static String _digest(String salt, String digits) =>
      sha256.convert(utf8.encode('$salt$digits')).toString();
}

/// The colors around the tiles.
enum AppLook { classic, light, black }

/// How the app talks and looks.
class Settings {
  static const minSpeed = 0.4;
  static const maxSpeed = 1.4;
  static const minPitch = 0.5;
  static const maxPitch = 1.5;

  /// The language of the words on the buttons.
  final AppLanguage language;

  /// The voices for each language. Null means the device's usual one.
  final VoiceChoice? voice;
  final VoiceChoice? koreanVoice;

  /// 1 is the voice's normal speed and pitch.
  ///
  /// The voice stretches finished sound to slow it down, and reshapes it to
  /// change its pitch, so other values sound less natural.
  final double speed;
  final double pitch;

  /// Say each word when it is picked, as well as the whole message.
  final bool speakEachWord;

  /// Once a message has been spoken, the next word starts a new one.
  final bool newMessageAfterSpeaking;
  final bool showCoreWords;
  final bool animateWords;
  final bool barOnRight;

  /// Learn which words are used together, to predict them better.
  final bool learnWords;

  final AppLook look;
  final bool bigWords;

  final bool showTurtle;

  /// Less movement and sound in practice, and it waits to be told to go on,
  /// for people who find a lot going on hard.
  final bool calmPractice;

  /// Null means settings and editing open without one.
  final Passcode? passcode;

  const Settings({
    this.language = AppLanguage.english,
    this.voice,
    this.koreanVoice,
    this.speed = 1,
    this.pitch = 1,
    this.speakEachWord = true,
    this.newMessageAfterSpeaking = false,
    this.showCoreWords = true,
    this.animateWords = true,
    this.barOnRight = true,
    this.learnWords = true,
    this.look = AppLook.classic,
    this.bigWords = false,
    this.passcode,
    this.showTurtle = true,
    this.calmPractice = false,
  });

  factory Settings.fromJson(Map<String, dynamic> json) {
    const defaults = Settings();
    return Settings(
      language: AppLanguage.values.firstWhere(
        (language) => language.code == json['language'],
        orElse: () => defaults.language,
      ),
      voice: _voiceFrom(json['voiceName'], json['voiceLocale']),
      koreanVoice: _voiceFrom(
        json['koreanVoiceName'],
        json['koreanVoiceLocale'],
      ),
      speed: _speedFrom(json),
      pitch: ((json['pitch'] as num?)?.toDouble() ?? defaults.pitch).clamp(
        minPitch,
        maxPitch,
      ),
      speakEachWord: json['speakEachWord'] as bool? ?? defaults.speakEachWord,
      newMessageAfterSpeaking:
          json['newMessageAfterSpeaking'] as bool? ??
          defaults.newMessageAfterSpeaking,
      showCoreWords: json['showCoreWords'] as bool? ?? defaults.showCoreWords,
      animateWords: json['animateWords'] as bool? ?? defaults.animateWords,
      barOnRight: json['barOnRight'] as bool? ?? defaults.barOnRight,
      learnWords: json['learnWords'] as bool? ?? defaults.learnWords,
      look: AppLook.values.asNameMap()[json['look']] ?? defaults.look,
      bigWords: json['bigWords'] as bool? ?? defaults.bigWords,
      showTurtle: json['showTurtle'] as bool? ?? defaults.showTurtle,
      calmPractice: json['calmPractice'] as bool? ?? defaults.calmPractice,
      passcode: switch (json['passcode']) {
        {'salt': final String salt, 'hash': final String hash} => Passcode._(
          salt,
          hash,
        ),
        _ => null,
      },
    );
  }

  VoiceChoice? voiceFor(AppLanguage language) =>
      language == AppLanguage.korean ? koreanVoice : voice;

  Settings withVoice(AppLanguage language, VoiceChoice? choice) =>
      language == AppLanguage.korean
      ? copyWith(koreanVoice: () => choice)
      : copyWith(voice: () => choice);

  static VoiceChoice? _voiceFrom(Object? name, Object? locale) =>
      name is String && locale is String ? VoiceChoice(name, locale) : null;

  static double _speedFrom(Map<String, dynamic> json) {
    final speed = (json['speed'] as num?)?.toDouble() ?? const Settings().speed;
    // 0.7 was the app's own choice at first, and made voices sound robotic.
    if (speed == 0.7 && json['voiceVersion'] == null) return 1;
    return speed.clamp(minSpeed, maxSpeed);
  }

  Map<String, dynamic> toJson() => {
    'voiceVersion': 2,
    'language': language.code,
    if (voice != null) 'voiceName': voice!.name,
    if (voice != null) 'voiceLocale': voice!.locale,
    if (koreanVoice != null) 'koreanVoiceName': koreanVoice!.name,
    if (koreanVoice != null) 'koreanVoiceLocale': koreanVoice!.locale,
    'speed': speed,
    'pitch': pitch,
    'speakEachWord': speakEachWord,
    'newMessageAfterSpeaking': newMessageAfterSpeaking,
    'showCoreWords': showCoreWords,
    'animateWords': animateWords,
    'barOnRight': barOnRight,
    'learnWords': learnWords,
    'look': look.name,
    'bigWords': bigWords,
    'showTurtle': showTurtle,
    'calmPractice': calmPractice,
    if (passcode != null)
      'passcode': {'salt': passcode!._salt, 'hash': passcode!._hash},
  };

  Settings copyWith({
    AppLanguage? language,
    VoiceChoice? Function()? voice,
    VoiceChoice? Function()? koreanVoice,
    double? speed,
    double? pitch,
    bool? speakEachWord,
    bool? newMessageAfterSpeaking,
    bool? showCoreWords,
    bool? animateWords,
    bool? barOnRight,
    bool? learnWords,
    AppLook? look,
    bool? bigWords,
    Passcode? Function()? passcode,
    bool? showTurtle,
    bool? calmPractice,
  }) {
    return Settings(
      language: language ?? this.language,
      voice: voice == null ? this.voice : voice(),
      koreanVoice: koreanVoice == null ? this.koreanVoice : koreanVoice(),
      speed: speed ?? this.speed,
      pitch: pitch ?? this.pitch,
      speakEachWord: speakEachWord ?? this.speakEachWord,
      newMessageAfterSpeaking:
          newMessageAfterSpeaking ?? this.newMessageAfterSpeaking,
      showCoreWords: showCoreWords ?? this.showCoreWords,
      animateWords: animateWords ?? this.animateWords,
      barOnRight: barOnRight ?? this.barOnRight,
      learnWords: learnWords ?? this.learnWords,
      look: look ?? this.look,
      bigWords: bigWords ?? this.bigWords,
      passcode: passcode == null ? this.passcode : passcode(),
      showTurtle: showTurtle ?? this.showTurtle,
      calmPractice: calmPractice ?? this.calmPractice,
    );
  }
}
