import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/aac_models.dart';
import '../models/phrase.dart';
import '../models/settings.dart';
import '../services/alert_service.dart';
import '../services/speech_service.dart';
import '../state/message_controller.dart';
import '../state/phrases_controller.dart';
import '../state/settings_controller.dart';
import '../state/vocabulary_controller.dart';
import '../widgets/app_colors.dart';
import '../widgets/board_grid.dart';
import '../widgets/flying_tile.dart';
import '../widgets/grid_size_dialog.dart';
import '../widgets/message_bar.dart';
import '../widgets/notice.dart';
import '../widgets/phrases_view.dart';
import '../widgets/side_bar.dart';
import 'settings_screen.dart';

/// The main screen: the message being built, above the board.
class TalkScreen extends StatefulWidget {
  final VocabularyController vocabulary;
  final MessageController message;
  final SettingsController settings;
  final PhrasesController phrases;
  final SpeechService speech;
  final AlertService alert;

  /// True if some saved boards could not be read.
  final bool boardsDamaged;

  const TalkScreen({
    super.key,
    required this.vocabulary,
    required this.message,
    required this.settings,
    required this.phrases,
    required this.speech,
    required this.alert,
    this.boardsDamaged = false,
  });

  @override
  State<TalkScreen> createState() => _TalkScreenState();
}

class _TalkScreenState extends State<TalkScreen> {
  final GlobalKey _messageBarKey = GlobalKey();
  final GlobalKey<NoticeAreaState> _notices = GlobalKey();
  OverlayEntry? _flyingTile;
  bool _warnedAboutVoice = false;
  bool _speechWorks = true;
  bool _phrasesOpen = false;

  VocabularyController get vocabulary => widget.vocabulary;
  MessageController get message => widget.message;
  Settings get settings => widget.settings.value;

  @override
  void initState() {
    super.initState();
    if (widget.boardsDamaged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showNotice(
          'Some saved boards could not be opened, so original boards are '
          'showing in their place. The damaged ones were kept.',
        );
      });
    }
  }

  @override
  void dispose() {
    _removeFlyingTile();
    super.dispose();
  }

  void _showNotice(String text) {
    if (!mounted) return;
    if (ModalRoute.of(context)?.isCurrent ?? true) {
      _notices.currentState?.show(text);
      return;
    }
    // Settings is open on top of this screen.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _onButtonTapped(AACButton button, Rect position) {
    switch (button.action) {
      case ButtonAction.speak:
        final startNew = settings.newMessageAfterSpeaking;
        if (settings.animateWords) _flyToMessage(button, position);
        message.add(button, startNewIfSpoken: startNew);
        if (settings.speakEachWord) _speakWord(button);
      case ButtonAction.openFolder:
        vocabulary.openPage(button.targetPageId);
      case ButtonAction.home:
        vocabulary.goHome();
      case ButtonAction.back:
        vocabulary.goBack();
    }
  }

  void _removeFlyingTile() {
    _flyingTile?.remove();
    _flyingTile?.dispose();
    _flyingTile = null;
  }

  void _flyToMessage(AACButton button, Rect start) {
    final bar = _messageBarKey.currentContext?.findRenderObject() as RenderBox?;
    if (bar == null) return;

    // Aim for where the new word will appear, but not past the Clear button.
    final barPosition = bar.localToGlobal(Offset.zero);
    final firstWord = barPosition.dx + 12;
    final lastWord =
        barPosition.dx +
        bar.size.width -
        3 * MessageBar.buttonWidth -
        MessageBar.wordWidth;
    final nextWord = firstWord + message.buttons.length * MessageBar.wordWidth;

    _removeFlyingTile();
    final entry = OverlayEntry(
      builder: (_) => FlyingTile(
        button: button,
        start: start,
        target: Offset(
          nextWord < lastWord ? nextWord : lastWord,
          barPosition.dy + bar.size.height / 2 - 22,
        ),
        onComplete: _removeFlyingTile,
      ),
    );
    _flyingTile = entry;
    Overlay.of(context).insert(entry);
  }

  void _clearMessage() {
    message.clear();
    widget.speech.stop();
  }

  Future<void> _speakMessage() async {
    final words = message.buttons;
    final result = await widget.speech.speak(message.textIn('en'));
    final wasHeard =
        result == SpeechResult.spoken || result == SpeechResult.noEnglishVoice;
    if (wasHeard && identical(words, message.buttons)) message.markSpoken();
    _reportSpeech(result);
  }

  Future<void> _speakWord(AACButton button) async {
    final result = await widget.speech.speak(button.spoken.of('en'));
    // One warning is enough while picking words. Speak always warns.
    if (result == SpeechResult.failed && !_speechWorks) return;
    _reportSpeech(result);
  }

  void _speakPhrase(Phrase phrase) {
    message.replace(phrase.buttons);
    _speakMessage();
  }

  void _reportSpeech(SpeechResult result) {
    if (result == SpeechResult.replaced) return;
    _speechWorks = result != SpeechResult.failed;
    switch (result) {
      case SpeechResult.spoken || SpeechResult.replaced:
        break;
      case SpeechResult.noEnglishVoice:
        if (_warnedAboutVoice) return;
        _warnedAboutVoice = true;
        _showNotice(
          'This device has no English voice, so words may sound wrong. Add one '
          'in its text-to-speech settings.',
        );
      case SpeechResult.failed:
        _showNotice(
          'The message could not be spoken. Try again, or show the screen.',
        );
    }
  }

  Future<void> _toggleAlert() async {
    if (widget.alert.playing.value) return widget.alert.stop();
    if (!await widget.alert.play()) {
      _showNotice('The alert sound could not be played.');
    }
  }

  Future<void> _savePhrase(Future<void> change) async {
    try {
      await change;
    } catch (e) {
      debugPrint('Saving phrases failed: $e');
      _showNotice('That change could not be saved on this device.');
    }
  }

  Future<void> _deletePhrase(Phrase phrase) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this phrase?'),
        content: Text(phrase.textIn('en')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _savePhrase(widget.phrases.remove(phrase));
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          settings: widget.settings,
          speech: widget.speech,
          pageName: vocabulary.currentPage.name.en,
          onGridSize: _editGridSize,
        ),
      ),
    );
  }

  void _setPhrasesOpen(bool open) => setState(() => _phrasesOpen = open);

  void _goBack() => _phrasesOpen ? _setPhrasesOpen(false) : vocabulary.goBack();

  void _goHome() {
    _setPhrasesOpen(false);
    vocabulary.goHome();
  }

  Future<void> _editGridSize() async {
    final page = vocabulary.currentPage;
    final result = await showDialog<GridSizeResult>(
      context: context,
      builder: (_) => GridSizeDialog(page: page),
    );

    try {
      switch (result) {
        case GridSizeChanged(:final rows, :final columns):
          await vocabulary.updatePage(
            page.copyWith(rows: rows, columns: columns),
          );
        case ResetBoards():
          await vocabulary.resetToStarter();
          message.clear();
        case null:
          break;
      }
    } catch (e) {
      debugPrint('Saving boards failed: $e');
      _showNotice('That change could not be saved on this device.');
    }
  }

  @override
  Widget build(BuildContext context) {
    // The device's Back button leaves a folder, and never closes the app in the
    // middle of a message.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goBack();
      },
      child: _screen(),
    );
  }

  Widget _screen() {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final bar = ListenableBuilder(
          listenable: Listenable.merge([vocabulary, widget.alert.playing]),
          builder: (_, _) => _sideBar(),
        );
        return AnnotatedRegion(
          value: SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
          ),
          child: Scaffold(
            backgroundColor: AppColors.frame,
            body: SafeArea(
              minimum: const EdgeInsets.all(5),
              child: Row(
                spacing: 5,
                children: [
                  if (!settings.barOnRight) bar,
                  Expanded(
                    key: const ValueKey('board'),
                    child: Column(
                      children: [
                        MessageBar(
                          key: _messageBarKey,
                          message: message,
                          onDeleteLast: message.removeLast,
                          onClear: _clearMessage,
                          onSpeak: _speakMessage,
                        ),
                        Expanded(
                          child: NoticeArea(
                            key: _notices,
                            child: Column(
                              children: [
                                ListenableBuilder(
                                  listenable: vocabulary,
                                  builder: (_, _) => _PageTitle(
                                    _phrasesOpen
                                        ? 'Phrases'
                                        : vocabulary.currentPage.name.en,
                                  ),
                                ),
                                Expanded(
                                  child: _phrasesOpen ? _phrases() : _board(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (settings.barOnRight) bar,
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _sideBar() {
    return SideBar(
      onHome: _phrasesOpen || !vocabulary.isHome ? _goHome : null,
      onBack: _phrasesOpen || vocabulary.canGoBack ? _goBack : null,
      phrasesOpen: _phrasesOpen,
      onPhrases: () => _setPhrasesOpen(!_phrasesOpen),
      alertPlaying: widget.alert.playing.value,
      onAlert: _toggleAlert,
      // Press and hold, so it isn't opened by accident while talking.
      onSettingsTap: () => _showNotice('Press and hold to open settings.'),
      onSettingsHold: _openSettings,
    );
  }

  Widget _board() {
    return ListenableBuilder(
      listenable: vocabulary,
      builder: (_, _) => BoardGrid(
        page: vocabulary.currentPage,
        // The home page already has these words in their own places.
        coreWords: settings.showCoreWords && !vocabulary.isHome
            ? vocabulary.coreWords
            : const [],
        onTap: _onButtonTapped,
      ),
    );
  }

  Widget _phrases() {
    return PhrasesView(
      phrases: widget.phrases,
      message: message,
      onSpeak: _speakPhrase,
      onSave: () => _savePhrase(widget.phrases.add(message.buttons)),
      onDelete: _deletePhrase,
    );
  }
}

/// The name of the open page.
class _PageTitle extends StatelessWidget {
  final String text;

  const _PageTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 26,
      child: Semantics(
        header: true,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text.toUpperCase(),
              semanticsLabel: text,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
