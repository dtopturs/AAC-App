/// One of the device's voices.
class VoiceChoice {
  final String name;
  final String locale;

  const VoiceChoice(this.name, this.locale);

  @override
  bool operator ==(Object other) =>
      other is VoiceChoice && other.name == name && other.locale == locale;

  @override
  int get hashCode => Object.hash(name, locale);
}

/// How the app talks and looks.
class Settings {
  static const minSpeed = 0.4;
  static const maxSpeed = 1.4;
  static const minPitch = 0.5;
  static const maxPitch = 1.5;

  /// Null means the device's usual English voice.
  final VoiceChoice? voice;

  /// 1 is the voice's normal speed and pitch.
  final double speed;
  final double pitch;

  /// Say each word when it is picked, as well as the whole message.
  final bool speakEachWord;

  /// Once a message has been spoken, the next word starts a new one.
  final bool newMessageAfterSpeaking;
  final bool showCoreWords;
  final bool animateWords;
  final bool barOnRight;

  const Settings({
    this.voice,
    this.speed = 0.7,
    this.pitch = 1,
    this.speakEachWord = true,
    this.newMessageAfterSpeaking = false,
    this.showCoreWords = true,
    this.animateWords = true,
    this.barOnRight = true,
  });

  factory Settings.fromJson(Map<String, dynamic> json) {
    const defaults = Settings();
    final name = json['voiceName'] as String?;
    final locale = json['voiceLocale'] as String?;
    return Settings(
      voice: name == null || locale == null ? null : VoiceChoice(name, locale),
      speed: ((json['speed'] as num?)?.toDouble() ?? defaults.speed).clamp(
        minSpeed,
        maxSpeed,
      ),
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
    );
  }

  Map<String, dynamic> toJson() => {
    if (voice != null) 'voiceName': voice!.name,
    if (voice != null) 'voiceLocale': voice!.locale,
    'speed': speed,
    'pitch': pitch,
    'speakEachWord': speakEachWord,
    'newMessageAfterSpeaking': newMessageAfterSpeaking,
    'showCoreWords': showCoreWords,
    'animateWords': animateWords,
    'barOnRight': barOnRight,
  };

  Settings copyWith({
    VoiceChoice? Function()? voice,
    double? speed,
    double? pitch,
    bool? speakEachWord,
    bool? newMessageAfterSpeaking,
    bool? showCoreWords,
    bool? animateWords,
    bool? barOnRight,
  }) {
    return Settings(
      voice: voice == null ? this.voice : voice(),
      speed: speed ?? this.speed,
      pitch: pitch ?? this.pitch,
      speakEachWord: speakEachWord ?? this.speakEachWord,
      newMessageAfterSpeaking:
          newMessageAfterSpeaking ?? this.newMessageAfterSpeaking,
      showCoreWords: showCoreWords ?? this.showCoreWords,
      animateWords: animateWords ?? this.animateWords,
      barOnRight: barOnRight ?? this.barOnRight,
    );
  }
}
