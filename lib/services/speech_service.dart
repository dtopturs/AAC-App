import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../models/settings.dart';

enum SpeechResult {
  spoken,

  /// It was spoken, but by a voice for another language.
  noEnglishVoice,

  /// Something newer was said, or it was stopped, before its sound began.
  replaced,
  failed,
}

/// Says text aloud with the device's own voice.
///
/// Someone may depend on this to talk, so it never fails silently: text only
/// counts as spoken once the voice has actually started.
class SpeechService {
  static const _patience = Duration(seconds: 5);

  final FlutterTts _tts = FlutterTts();

  /// Asked before every message, so changes apply right away.
  final Settings Function() _settings;

  /// Goes up with every message and every stop, so work for an older message
  /// can tell that it is no longer wanted.
  int _turn = 0;

  /// Completes with whether the newest message's sound began. Null until that
  /// message has been handed to the engine, because anything reported before
  /// then is about an older one.
  Completer<bool>? _starting;

  /// Completes when the newest message has been said to its end.
  Completer<void>? _saying;

  SpeechService([this._settings = Settings.new]) {
    _tts.setStartHandler(() => _report(true));
    _tts.setCompletionHandler(() {
      final saying = _saying;
      if (saying != null && !saying.isCompleted) saying.complete();
    });
    _tts.setErrorHandler((error) {
      // Browsers report being interrupted by the next message as an error.
      if (error == 'canceled' || error == 'interrupted') return;
      debugPrint('Speech error: $error');
      _report(false);
    });
  }

  /// Replaces whatever is being said.
  Future<SpeechResult> speak(String text) async {
    final turn = ++_turn;
    _abandon();
    final attempt = _Attempt(turn);
    final first = await _try(text, attempt);
    if (turn != _turn) return SpeechResult.replaced;
    if (first) return attempt.result;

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
    return second ? attempt.result : SpeechResult.failed;
  }

  /// Waits until [text], the message just spoken, has been said to its end.
  Future<void> finished(String text) async {
    // Long enough for slow speech, in case the end is never reported.
    final longest = Duration(seconds: 4, milliseconds: 250 * text.length);
    await _saying?.future.timeout(longest, onTimeout: () {});
  }

  Future<void> stop() async {
    _turn++;
    _abandon();
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('Stopping speech failed: $e');
    }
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
    attempt.hasEnglish = await _tts.setLanguage('en-US') != 0;
    attempt.engineAnswered = true;
    final settings = _settings();
    final voice = settings.voice;
    if (voice != null) {
      // If the voice was removed, the usual English one stays in use.
      await _tts.setVoice({'name': voice.name, 'locale': voice.locale});
    }
    // The plugin's normal speed is 1 in browsers and 0.5 everywhere else.
    await _tts.setSpeechRate(kIsWeb ? settings.speed : settings.speed / 2);
    await _tts.setPitch(settings.pitch);
    if (attempt.turn != _turn) return false;
    await _tts.stop();
    // Browsers finish stopping a moment later, and the plugin ignores new text
    // until then.
    if (kIsWeb) await Future<void>.delayed(const Duration(milliseconds: 80));
    if (attempt.turn != _turn) return false;

    final starting = _starting = Completer<bool>();
    _saying = Completer<void>();
    final answer = await _tts.speak(text);
    // Browsers don't reliably say when sound starts, only when it fails.
    if (kIsWeb) return true;
    return answer == 0 ? false : starting.future;
  }

  /// Stops waiting for the last message, and ignores what is reported about it.
  void _abandon() {
    _report(false);
    _starting = null;
    final saying = _saying;
    if (saying != null && !saying.isCompleted) saying.complete();
    _saying = null;
  }

  void _report(bool started) {
    final starting = _starting;
    if (starting != null && !starting.isCompleted) starting.complete(started);
  }

  /// The English voices that work without internet, in a steady order.
  Future<List<VoiceChoice>> englishVoices() async {
    try {
      final found = await _tts.getVoices.timeout(_patience);
      final voices = [
        for (final voice in found as List<dynamic>? ?? const [])
          if (voice case {'name': final String name, 'locale': final String at}
              when at.toLowerCase().startsWith('en') &&
                  voice['network_required'] != '1' &&
                  !'${voice['features']}'.contains('notInstalled'))
            VoiceChoice(name, at),
      ];
      return voices.toSet().toList()..sort(
        (a, b) => '${a.locale} ${a.name}'.compareTo('${b.locale} ${b.name}'),
      );
    } catch (e) {
      debugPrint('Listing voices failed: $e');
      return const [];
    }
  }
}

class _Attempt {
  final int turn;
  bool engineAnswered = false;
  bool hasEnglish = true;

  _Attempt(this.turn);

  SpeechResult get result =>
      hasEnglish ? SpeechResult.spoken : SpeechResult.noEnglishVoice;
}
