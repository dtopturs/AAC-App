import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../models/settings.dart';

enum SpeechResult {
  spoken,

  /// It was spoken, but by a voice for another language.
  noEnglishVoice,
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

  /// The message being started. Completes with whether its sound began.
  Completer<bool>? _starting;

  SpeechService([this._settings = Settings.new]) {
    _tts.setStartHandler(() => _finish(true));
    _tts.setErrorHandler((error) {
      // Browsers report being interrupted by the next message as an error.
      if (error == 'canceled' || error == 'interrupted') return;
      debugPrint('Speech error: $error');
      _finish(false);
    });
  }

  /// Replaces whatever is being said.
  Future<SpeechResult> speak(String text) async {
    _finish(true);
    final attempt = _Attempt();
    if (await _try(text, attempt)) return attempt.result;

    // The engine answers but nothing is heard: it may have crashed, and it
    // stays broken until it is started again. If it isn't answering at all it
    // is still starting up, and restarting would only take longer.
    if (!attempt.engineAnswered || kIsWeb) return SpeechResult.failed;
    try {
      final engine = await _tts.getDefaultEngine.timeout(_patience);
      if (engine is! String) return SpeechResult.failed;
      await _tts.setEngine(engine).timeout(_patience);
    } catch (e) {
      debugPrint('Restarting speech failed: $e');
      return SpeechResult.failed;
    }
    return await _try(text, attempt) ? attempt.result : SpeechResult.failed;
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

  Future<void> stop() async {
    _finish(true);
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('Stopping speech failed: $e');
    }
  }

  Future<bool> _try(String text, _Attempt attempt) {
    final starting = _starting = Completer<bool>();
    unawaited(
      _send(text, attempt, starting).catchError((Object e) {
        debugPrint('Speaking failed: $e');
        if (!starting.isCompleted) starting.complete(false);
      }),
    );
    return starting.future.timeout(_patience, onTimeout: () => false);
  }

  Future<void> _send(
    String text,
    _Attempt attempt,
    Completer<bool> starting,
  ) async {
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
    await _tts.stop();
    // Browsers finish stopping a moment later, and the plugin ignores new text
    // until then.
    if (kIsWeb) await Future<void>.delayed(const Duration(milliseconds: 80));
    if (starting.isCompleted) return;

    final answer = await _tts.speak(text);
    // Browsers don't reliably say when sound starts, only when it fails.
    if (kIsWeb) _finish(true);
    if (answer == 0) _finish(false);
  }

  void _finish(bool started) {
    final starting = _starting;
    if (starting != null && !starting.isCompleted) starting.complete(started);
  }
}

class _Attempt {
  bool engineAnswered = false;
  bool hasEnglish = true;

  SpeechResult get result =>
      hasEnglish ? SpeechResult.spoken : SpeechResult.noEnglishVoice;
}
