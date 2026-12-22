import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../models/aac_models.dart';
import '../models/settings.dart';
import 'sentence.dart';

enum SpeechResult {
  spoken,

  /// It was spoken, but by a voice for another language.
  noEnglishVoice,

  /// There is no working Korean voice, so it was said in English if possible.
  noKoreanVoice,

  /// Something newer was said, or it was stopped, before its sound began.
  replaced,
  failed;

  bool get wasHeard =>
      this == spoken || this == noEnglishVoice || this == noKoreanVoice;
}

/// Says text aloud with the device's own voice.
///
/// Someone may depend on this to talk, so it never fails silently: text only
/// counts as spoken once the voice has actually started.
class SpeechService {
  static const _patience = Duration(seconds: 5);

  /// How long a short word may take to end before the next one cuts it off.
  static const _wordEnd = Duration(milliseconds: 900);

  /// Longer than this, in English letters, is a message, not a word.
  static const _wordLength = 20;

  final FlutterTts _tts = FlutterTts();

  /// Asked before every message, so changes apply right away.
  final Settings Function() _settings;

  /// The language of the words on the buttons.
  AppLanguage get language => _settings().language;

  /// Goes up with every message and every stop, so work for an older message
  /// can tell that it is no longer wanted.
  int _turn = 0;

  /// Completes with whether the newest message's sound began. Null until that
  /// message has been handed to the engine, because anything reported before
  /// then is about an older one.
  Completer<bool>? _starting;

  /// Completes when the newest message has been said to its end.
  Completer<void>? _saying;

  /// What can be heard now, and completes when it ends. Null if it is silent.
  Completer<void>? _sound;
  String _soundText = '';

  SpeechService([this._settings = Settings.new]) {
    _tts.setStartHandler(() {
      _sound ??= Completer<void>();
      _report(true);
    });
    _tts.setCompletionHandler(() {
      _endSound();
      _endMessage();
    });
    _tts.setErrorHandler((error) {
      // Browsers report being interrupted by the next message as an error.
      if (error == 'canceled' || error == 'interrupted') return;
      debugPrint('Speech error: $error');
      _endSound();
      _report(false);
    });
  }

  /// Replaces whatever is being said. A short word is first said to its end.
  /// The voice fits the language of [text]. [as] is a voice to use instead of
  /// the chosen one, at its natural pitch. [english] is said if [text] is Korean
  /// and there is no voice for it.
  Future<SpeechResult> speak(
    String text, {
    VoiceChoice? as,
    String? english,
  }) async {
    final result = await _speak(text, as, english);
    // Nobody has to wait for the end of something that isn't heard.
    if (result == SpeechResult.failed) _endMessage();
    return result;
  }

  Future<SpeechResult> _speak(
    String text,
    VoiceChoice? as,
    String? english,
  ) async {
    final language = languageOf(text, this.language);
    // Without Korean letters, so an English voice can say it.
    final canFallBack =
        language == AppLanguage.korean &&
        english != null &&
        languageOf(english, AppLanguage.korean) == AppLanguage.english;
    final turn = ++_turn;
    _abandon();
    await _letWordEnd();
    if (turn != _turn) return SpeechResult.replaced;
    final attempt = _Attempt(turn, as, language, canFallBack ? english : null);
    final first = await _try(text, attempt);
    if (turn != _turn) return SpeechResult.replaced;
    if (first) return attempt.result;

    // An online voice may only be missing its connection.
    if ((as ?? _settings().voiceFor(language))?.isOnline ?? false) {
      attempt.offline = true;
      final offline = await _try(text, attempt);
      if (turn != _turn) return SpeechResult.replaced;
      if (offline) return attempt.result;
    }

    // The engine answers but nothing is heard: it may have crashed, and it
    // stays broken until it is started again. If it isn't answering at all it
    // is still starting up, and restarting would only take longer.
    if (!attempt.engineAnswered || kIsWeb) return SpeechResult.failed;
    try {
      final engine = await _tts.getDefaultEngine.timeout(_patience);
      if (turn != _turn) return SpeechResult.replaced;
      if (engine is! String) return SpeechResult.failed;
      await _tts.setEngine(engine).timeout(_patience);
    } catch (e) {
      debugPrint('Restarting speech failed: $e');
      return turn == _turn ? SpeechResult.failed : SpeechResult.replaced;
    }
    if (turn != _turn) return SpeechResult.replaced;
    final second = await _try(text, attempt);
    if (turn != _turn) return SpeechResult.replaced;
    if (second) return attempt.result;

    // Android can offer a language whose voice was never downloaded. Being heard
    // in English is better than not being heard.
    if (!canFallBack || attempt.isMissing) return SpeechResult.failed;
    attempt.isMissing = true;
    final inEnglish = await _try(text, attempt);
    if (turn != _turn) return SpeechResult.replaced;
    return inEnglish ? attempt.result : SpeechResult.failed;
  }

  /// Waits until [text], the message just spoken, has been said to its end.
  Future<void> finished(String text) async {
    // Long enough for slow speech, in case the end is never reported.
    final longest = Duration(
      seconds: 4,
      milliseconds: 250 * spokenLength(text),
    );
    await _saying?.future.timeout(longest, onTimeout: () {});
  }

  Future<void> stop() async {
    _turn++;
    _abandon();
    _endSound();
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('Stopping speech failed: $e');
    }
  }

  /// Cutting a word off in the middle is heard as a click, so a word that is
  /// nearly over gets to finish. Only the newest word waiting is then said.
  Future<void> _letWordEnd() async {
    final sound = _sound;
    if (sound == null || spokenLength(_soundText) > _wordLength) return;
    await sound.future.timeout(_wordEnd, onTimeout: () {});
  }

  void _endSound() {
    final sound = _sound;
    _sound = null;
    if (sound != null && !sound.isCompleted) sound.complete();
  }

  /// Returns whether the sound began.
  Future<bool> _try(String text, _Attempt attempt) async {
    _starting = null;
    try {
      return await _send(text, attempt).timeout(_patience);
    } catch (e) {
      debugPrint('Speaking failed: $e');
      return false;
    }
  }

  Future<bool> _send(String text, _Attempt attempt) async {
    // Set every time: the plugin goes back to the device's own language
    // whenever its engine starts, including after a crash.
    var language = attempt.language;
    if (!attempt.isMissing) {
      attempt.isMissing = await _tts.setLanguage(language.locale) == 0;
    }
    if (attempt.isMissing && attempt.english != null) {
      language = AppLanguage.english;
      text = attempt.english!;
      await _tts.setLanguage(language.locale);
    }
    attempt.engineAnswered = true;
    final settings = _settings();
    final voice = attempt.voice ?? settings.voiceFor(language);
    if (voice != null && !(attempt.offline && voice.isOnline)) {
      // If the voice was removed, the language's usual one stays in use.
      await _tts.setVoice({'name': voice.name, 'locale': voice.locale});
    }
    // The plugin's normal speed is 1 in browsers and 0.5 everywhere else.
    await _tts.setSpeechRate(kIsWeb ? settings.speed : settings.speed / 2);
    await _tts.setPitch(attempt.voice == null ? settings.pitch : 1);
    if (attempt.turn != _turn) return false;
    await _tts.stop();
    _endSound();
    // Browsers finish stopping a moment later, and the plugin ignores new text
    // until then.
    if (kIsWeb) await Future<void>.delayed(const Duration(milliseconds: 80));
    if (attempt.turn != _turn) return false;

    final starting = _starting = Completer<bool>();
    _saying = Completer<void>();
    _soundText = text;
    final answer = await _tts.speak(asSentence(text));
    // Browsers don't reliably say when sound starts, only when it fails.
    if (kIsWeb) return true;
    return answer == 0 ? false : starting.future;
  }

  /// Stops waiting for the last message, and ignores what is reported about it.
  void _abandon() {
    _report(false);
    _starting = null;
    _endMessage();
    _saying = null;
  }

  void _endMessage() {
    final saying = _saying;
    if (saying != null && !saying.isCompleted) saying.complete();
  }

  void _report(bool started) {
    final starting = _starting;
    if (starting != null && !starting.isCompleted) starting.complete(started);
  }

  /// The voices for [language] that can be used now, in a steady order. Ones
  /// that need internet come last.
  Future<List<VoiceChoice>> voicesFor(AppLanguage language) async {
    try {
      final found = await _tts.getVoices.timeout(_patience);
      final voices = [
        for (final voice in found as List<dynamic>? ?? const [])
          if (voice case {'name': final String name, 'locale': final String at}
              when at.toLowerCase().startsWith(language.code) &&
                  (voice['network_required'] != '1' ||
                      name.endsWith('-network')) &&
                  !'${voice['features']}'.contains('notInstalled'))
            VoiceChoice(name, at),
      ];
      // Android lists the usual voice of each country twice.
      bool isRepeated(VoiceChoice voice) =>
          voice.name.endsWith('-language') &&
          voices.any((v) => v.locale == voice.locale && v.name != voice.name);
      String order(VoiceChoice voice) =>
          '${voice.isOnline ? 1 : 0} ${voice.locale} ${voice.name}';
      return voices.toSet().where((voice) => !isRepeated(voice)).toList()
        ..sort((a, b) => order(a).compareTo(order(b)));
    } catch (e) {
      debugPrint('Listing voices failed: $e');
      return const [];
    }
  }
}

class _Attempt {
  final int turn;

  /// Null for the voice chosen in settings.
  final VoiceChoice? voice;
  bool engineAnswered = false;

  /// What the text is written in.
  final AppLanguage language;

  /// What to say instead if there is no voice for [language].
  final String? english;

  /// Whether there is no voice for [language].
  bool isMissing = false;

  /// Whether to leave out a voice that needs internet.
  bool offline = false;

  _Attempt(this.turn, this.voice, this.language, this.english);

  SpeechResult get result => !isMissing
      ? SpeechResult.spoken
      : language == AppLanguage.korean
      ? SpeechResult.noKoreanVoice
      : SpeechResult.noEnglishVoice;
}
