import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/aac_models.dart';
import '../models/settings.dart';
import '../services/sentence.dart';
import '../services/speech_service.dart';
import '../services/talker.dart';
import '../services/word_index.dart';
import '../state/message_controller.dart';
import '../state/settings_controller.dart';
import '../state/vocabulary_controller.dart';
import 'activities.dart';
import 'postcard.dart';
import 'practice_log.dart';
import 'practice_session.dart';
import 'practice_sounds.dart';
import 'turtle_view.dart';
import 'turtle_voice.dart';

/// Runs a round of practice: what the turtle says and does, and when.
///
/// The app never talks over the person: the turtle waits until they have been
/// heard, and stays quiet if they say something else.
class PracticeController extends ChangeNotifier {
  /// How long nothing happens before the turtle offers some help, once.
  static const _quietTime = Duration(seconds: 12);

  /// Long enough to look at what changed before the next step.
  static const _afterReply = Duration(milliseconds: 1500);

  /// When the reply wasn't heard to its end, there is more to read.
  static const _afterSilentReply = Duration(seconds: 4);

  final VocabularyController vocabulary;
  final MessageController message;
  final Talker talker;
  final SettingsController settings;
  final PracticeLog log;

  /// Called when speaking worked or didn't, to warn about it.
  final ValueChanged<SpeechResult> onSpeech;

  /// Called when the person asks to stop.
  final VoidCallback onLeave;
  final VoidCallback onFinished;

  /// Called with every new question.
  final VoidCallback onAsk;

  final _sounds = PracticeSounds();

  PracticeSession? _session;

  /// What was being said before practice, to put back afterwards.
  List<AACButton> _messageBefore = const [];
  bool _wasSpoken = false;

  /// The message the turtle is answering.
  List<AACButton>? _answer;
  VoiceChoice? _voice;
  AppLanguage _voiceLanguage = AppLanguage.english;
  Timer? _quiet;
  Timer? _advance;

  /// Runs for a moment after each question, so pressing Next twice doesn't
  /// skip it.
  Timer? _justAsked;

  /// Goes up with everything that happens, so older plans are dropped.
  int _turn = 0;
  bool _hasOffered = false;
  bool _onBoard = false;
  bool _speakIsNext = false;
  int _ideaPage = 0;

  String _bubble = '';
  TurtleMood _mood = TurtleMood.waving;
  bool _showsIdeas = false;
  String? _suggested;
  Postcard? _postcard;

  PracticeController({
    required this.vocabulary,
    required this.message,
    required this.talker,
    required this.settings,
    required this.log,
    required this.onSpeech,
    required this.onLeave,
    required this.onFinished,
    required this.onAsk,
  });

  PracticeSession? get session => _session;
  WordIndex get index => vocabulary.index;
  Settings get _settings => settings.value;
  bool get isCalm => _settings.calmPractice;

  /// Whether a round is going on.
  bool get isOn => !(_session?.isFinished ?? true);
  bool get isFinished => _session?.isFinished ?? false;

  /// What the turtle says, and how it looks.
  String get bubble => _bubble;
  TurtleMood get mood => _mood;

  /// Whether pictures to answer with, or the word to find, are shown.
  bool get showsIdeas => _showsIdeas;

  /// The idea with a ring around it.
  String? get suggested => _suggested;

  /// The card for the round that just finished, if anything was said.
  Postcard? get postcard => _postcard;

  /// Whether the step is answered on the board, and not with big pictures.
  bool get usesBoard => switch (_session?.step.kind) {
    ActivityKind.thisOrThat || ActivityKind.dayOut => _onBoard,
    _ => true,
  };

  /// Up to three ideas at a time. "Something else" brings the next ones.
  List<String> get ideas {
    final all = _session?.ideas ?? const <String>[];
    if (all.length <= 3) return all;
    final pages = (all.length / 3).ceil();
    return all.skip(_ideaPage % pages * 3).take(3).toList();
  }

  bool get hasMoreIdeas => (_session?.ideas.length ?? 0) > 3;

  bool get canHelp {
    final session = _session;
    if (session == null || session.isAnswered) return false;
    return session.ideas.isNotEmpty || session.help == 0;
  }

  /// The next word to press, once the turtle shows the way.
  WordPlace? get wayTo {
    final word = _nextHelpWord;
    return word == null ? null : index.placeOfWord(word.label.en);
  }

  bool get speakIsNext {
    final session = _session;
    if (session == null || !isOn || session.isAnswered || !usesBoard) {
      return false;
    }
    if (message.isEmpty) return false;
    // Only for asking to stop: everything else counts when it is picked.
    if (session.step.kind == ActivityKind.wordHunt) return _speakIsNext;
    return _speakIsNext ||
        (session.help >= 2 &&
            session.ideas.isNotEmpty &&
            _nextHelpWord == null);
  }

  AACButton? get _nextHelpWord {
    final session = _session;
    if (session == null || !isOn || session.isAnswered || !usesBoard) {
      return null;
    }
    if (session.help < 2 || session.ideas.isEmpty) return null;
    final wanted = index.wordsIn(session.ideas.first);
    var done = 0;
    for (final button in message.buttons.skip(session.startButtons.length)) {
      if (done < wanted.length && button.label.en == wanted[done].label.en) {
        done++;
      }
    }
    return done < wanted.length ? wanted[done] : null;
  }

  /// Finds a voice for the turtle in time for its first words.
  Future<void> prepare() async {
    final language = _settings.language;
    final voices = await talker.speech.voicesFor(language);
    _voice = turtleVoice(voices, _settings.voiceFor(language));
    _voiceLanguage = language;
  }

  /// Returns false if the boards have no words for this.
  bool start(ActivityKind? kind) {
    final session = PracticeSession.start(
      index,
      kind: kind,
      own: log.ownPrompts,
      recent: log.recent,
      language: _settings.language,
    );
    if (session == null) return false;
    if (_session == null) {
      _messageBefore = message.buttons;
      _wasSpoken = message.isSpoken;
    }
    _session = session;
    _postcard = null;
    _ask();
    return true;
  }

  /// Starts every step from the home page, with only the words it begins with.
  Future<void> _ask() async {
    final turn = _begin();
    final session = _session!;
    _justAsked?.cancel();
    _justAsked = Timer(const Duration(milliseconds: 700), () {});
    onAsk();
    _hasOffered = false;
    _onBoard = false;
    _showsIdeas = false;
    _suggested = null;
    _ideaPage = 0;
    _mood = switch (session.step.kind) {
      _ when session.number == 1 => TurtleMood.waving,
      ActivityKind.wordHunt => TurtleMood.pointing,
      _ => TurtleMood.thinking,
    };
    message.replace(session.startButtons);
    vocabulary.goHome();
    _show(session.step.say);
    await _turtleSays(session.step.say);
    if (turn == _turn) _waitQuietly();
  }

  /// Drops everything that was planned, and returns the new turn.
  int _begin() {
    _quiet?.cancel();
    _advance?.cancel();
    _speakIsNext = false;
    return ++_turn;
  }

  void _show(String text) {
    _bubble = text;
    notifyListeners();
  }

  /// Returns whether it was heard to its end.
  Future<bool> _turtleSays(String text) async {
    // A helper's question can be in the other language.
    final fits = languageOf(text, _settings.language) == _voiceLanguage;
    final result = await talker.sayText(text, as: fits ? _voice : null);
    if (result == SpeechResult.replaced || result == SpeechResult.failed) {
      return false;
    }
    final turn = talker.turn;
    await talker.speech.finished(text);
    return turn == talker.turn;
  }

  void repeat() {
    final session = _session;
    if (session == null || !isOn) return;
    if (session.isAnswered) {
      _reply(_bubble, const [], null, movesOn: true);
    } else {
      _turtleSays(session.step.say);
    }
  }

  void _waitQuietly() {
    if (_hasOffered || !isOn || _session!.isAnswered) return;
    _quiet?.cancel();
    _quiet = Timer(_quietTime, _offer);
  }

  /// Shows some help without a sound, for someone who doesn't know what to do.
  void _offer() {
    final session = _session;
    if (session == null || !isOn || session.isAnswered) return;
    _hasOffered = true;
    final hasSaidSomething =
        message.buttons.length > session.startButtons.length;
    if (!usesBoard) {
      _suggested = ideas.firstOrNull;
    } else if (hasSaidSomething && session.step.kind != ActivityKind.wordHunt) {
      _speakIsNext = true;
    } else {
      _showsIdeas = true;
    }
    notifyListeners();
  }

  /// Someone picked a word. [said] is what is spoken for it, if anything, and
  /// [saying] ends when that begins.
  void onPicked(List<AACButton> said, {Future<void>? saying}) {
    final session = _session;
    if (session == null || !isOn) return;
    if (session.isAnswered) return;
    final reply = session.respond(message.buttons, spoken: false);
    if (reply.outcome == PracticeOutcome.wait) {
      _begin();
      _speakIsNext = PracticeSession.saysSomething(said.last);
      _waitQuietly();
      notifyListeners();
      return;
    }
    _react(reply, said, saying);
  }

  /// Someone spoke their whole message.
  void onSpoken(List<AACButton> said) {
    final session = _session;
    if (session == null || !isOn) return;
    final wasAnswered = session.isAnswered;
    final reply = session.respond(said, spoken: true);
    if (!wasAnswered || reply.outcome == PracticeOutcome.leave) {
      _react(reply, said, null);
    } else if (identical(said, _answer)) {
      // The same answer again, as a whole. The turtle was quiet meanwhile.
      _reply(_bubble, said, null, movesOn: true);
    }
  }

  Future<void> _react(
    PracticeReply reply,
    List<AACButton> said,
    Future<void>? saying,
  ) async {
    if (reply.outcome == PracticeOutcome.wait) return;
    if (reply.outcome == PracticeOutcome.leave) return onLeave();
    var text = reply.text;
    switch (reply.outcome) {
      case PracticeOutcome.moreIdeas:
        _ideaPage++;
        _showsIdeas = true;
        _suggested = null;
        _mood = TurtleMood.thinking;
        text = _session!.texts.turtleMoreIdeas;
      case PracticeOutcome.keepLooking:
        _mood = TurtleMood.pointing;
        _showsIdeas = true;
      case PracticeOutcome.no:
        _mood = TurtleMood.resting;
      default:
        _mood = TurtleMood.happy;
    }
    if (reply.movesOn) {
      // Back to the picture, to see what changed in it.
      _onBoard = false;
      _showsIdeas = false;
      _suggested = null;
    }
    _show(text);
    await _reply(text, said, saying, movesOn: reply.movesOn);
  }

  /// Answers once the person has been heard, and then goes on. If they have
  /// started on something else by then, it waits for Next: nothing they are
  /// saying is ever cut off or cleared.
  Future<void> _reply(
    String text,
    List<AACButton> said,
    Future<void>? saying, {
    required bool movesOn,
  }) async {
    final turn = _begin();
    final answer = _answer = message.buttons;
    final page = vocabulary.currentPage.id;
    final canSpeak = await talker.hasBeenHeard(said, saying);
    if (turn != _turn) return;
    var wasHeard = false;
    if (canSpeak) {
      if (movesOn && !isCalm) unawaited(_sounds.pop());
      final speaking = _turtleSays(text);
      final speechTurn = talker.turn;
      wasHeard = await speaking;
      if (turn != _turn) return;
      if (movesOn && !isCalm) {
        _advance = Timer(wasHeard ? _afterReply : _afterSilentReply, () {
          if (talker.turn == speechTurn &&
              identical(message.buttons, answer) &&
              vocabulary.currentPage.id == page) {
            next();
          }
        });
      }
    }
    if (!movesOn) _waitQuietly();
  }

  /// Answers with one of the pictures.
  void choose(String idea) {
    final session = _session;
    if (session == null || !isOn || session.isAnswered) return;
    message.replace([...session.startButtons, ...index.wordsIn(idea)]);
    final said = message.buttons;
    final isHunt = session.step.kind == ActivityKind.wordHunt;
    final reply = session.respond(said, spoken: !isHunt);
    _react(reply, said, talker.say(said).then(onSpeech));
  }

  /// Neither of the two.
  void chooseNeither() {
    final no = index.placeOfWord('no')?.button;
    choose(no?.label.en ?? 'no');
  }

  void moreIdeas() {
    _ideaPage++;
    _suggested = null;
    _begin();
    _waitQuietly();
    notifyListeners();
  }

  /// Answers this step with the whole board instead of a few pictures.
  void openBoard() {
    _begin();
    _onBoard = true;
    _suggested = null;
    _waitQuietly();
    notifyListeners();
  }

  /// A little more help every time.
  void helpMe() {
    final session = _session;
    if (session == null || !canHelp) return;
    _begin();
    // Whoever asks doesn't need to be offered help any more.
    _hasOffered = true;
    final idea = session.ideas.firstOrNull;
    // With pictures there is no way to show, so one step less.
    session.help = min(
      session.help + (!usesBoard && session.help == 1 ? 2 : 1),
      PracticeSession.maxHelp,
    );
    if (idea == null) {
      return _explain(session.texts.turtleAnything, TurtleMood.resting);
    }
    if (session.help == PracticeSession.maxHelp) return choose(idea);
    if (!usesBoard) {
      _ideaPage = 0;
      _suggested = idea;
      final word = _inline(index.textOf(idea, session.language.code));
      return _explain(
        '${word[0].toUpperCase()}${word.substring(1)}?',
        TurtleMood.thinking,
      );
    }
    _showsIdeas = true;
    if (session.help == 2) {
      return _explain(session.texts.turtleFollowRing, TurtleMood.pointing);
    }
    _explain(
      session.step.kind == ActivityKind.wordHunt
          ? session.texts.turtleLooksLike
          : session.texts.turtleSomeIdeas,
      TurtleMood.thinking,
    );
  }

  static String _inline(String idea) =>
      idea.replaceFirst(RegExp(r'[.,!?]+$'), '');

  /// The question stays in sight while there is one.
  void _explain(String text, TurtleMood mood) {
    _mood = mood;
    _show(isOn ? '${_session!.step.say}\n$text' : text);
    _turtleSays(text);
  }

  /// Goes on to the next step, answered or not.
  void next() {
    final session = _session;
    if (session == null || !isOn || (_justAsked?.isActive ?? false)) return;
    session.next();
    if (session.isFinished) {
      _finish(session);
    } else {
      _ask();
    }
  }

  Future<void> _finish(PracticeSession session) async {
    final turn = _begin();
    message.clear();
    final words = [
      for (final result in session.results)
        if (result.word case final button?)
          PostcardWord(_wordsOf(session, result, button), button.picture),
    ];
    // Nothing was said that could go on a card.
    final postcard = words.isEmpty
        ? null
        : Postcard(
            time: DateTime.now(),
            title: _title(session),
            place: session.trip,
            words: words,
          );
    _postcard = postcard;
    _save(log.add(session, postcard: postcard));
    _mood = TurtleMood.happy;
    final text = postcard == null
        ? session.texts.turtleThanksForComing
        : session.texts.turtlePostcard;
    _show(text);
    onFinished();
    await talker.stop();
    if (turn != _turn) return;
    if (!isCalm) unawaited(_sounds.done());
    await _turtleSays(text);
  }

  static String _title(PracticeSession session) =>
      (session.trip?.title ?? session.kind?.title)?.of(session.language.code) ??
      session.texts.postcardUntitled;

  /// A sentence they made is worth more than its last word.
  static String _wordsOf(
    PracticeSession session,
    StepResult result,
    AACButton button,
  ) {
    final language = session.language.code;
    return result.step.kind == ActivityKind.makeIt
        ? '${session.index.textOf(result.step.start, language)} ${result.said}'
        : button.label.of(language);
  }

  void speakPostcard(Postcard card) => _turtleSays(card.spoken);

  void _save(Future<void> change) {
    unawaited(
      change.catchError((Object e) => debugPrint('Saving practice failed: $e')),
    );
  }

  /// Goes back to talking, whether or not the round was finished.
  void end({bool stopTalking = true}) {
    final session = _session;
    if (session == null) return;
    _begin();
    if (!session.isFinished) _save(log.add(session));
    if (stopTalking) talker.stop();
    message.replace(_messageBefore);
    if (_wasSpoken) message.markSpoken();
    _messageBefore = const [];
    _session = null;
    _postcard = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _begin();
    _justAsked?.cancel();
    _sounds.dispose();
    super.dispose();
  }
}
