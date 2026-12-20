import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/aac_models.dart';
import '../models/board_editing.dart';
import '../models/phrase.dart';
import '../models/settings.dart';
import '../services/alert_service.dart';
import '../services/backup.dart';
import '../services/media_library.dart';
import '../services/speech_service.dart';
import '../services/talker.dart';
import '../services/word_index.dart';
import '../services/word_predictor.dart';
import '../state/message_controller.dart';
import '../state/phrases_controller.dart';
import '../state/settings_controller.dart';
import '../state/vocabulary_controller.dart';
import '../widgets/backup_section.dart';
import '../widgets/board_grid.dart';
import '../widgets/edit_bar.dart';
import '../widgets/flying_tile.dart';
import '../widgets/frame_look.dart';
import '../widgets/grid_size_dialog.dart';
import '../widgets/keyboard_view.dart';
import '../widgets/message_bar.dart';
import '../widgets/notice.dart';
import '../widgets/passcode_dialog.dart';
import '../widgets/phrases_view.dart';
import '../widgets/search_view.dart';
import '../widgets/side_bar.dart';
import 'button_editor.dart';
import 'settings_screen.dart';

/// What is shown below the message.
enum _Panel { board, phrases, keyboard, search }

/// The main screen: the message being built, above the board.
class TalkScreen extends StatefulWidget {
  final VocabularyController vocabulary;
  final MessageController message;
  final SettingsController settings;
  final PhrasesController phrases;
  final WordPredictor predictor;
  final Talker talker;
  final AlertService alert;

  /// Null where files can't be kept, as in a browser.
  final EarlierVersions? earlier;

  /// True if some saved boards could not be read.
  final bool boardsDamaged;

  const TalkScreen({
    super.key,
    required this.vocabulary,
    required this.message,
    required this.settings,
    required this.phrases,
    required this.predictor,
    required this.talker,
    required this.alert,
    this.earlier,
    this.boardsDamaged = false,
  });

  @override
  State<TalkScreen> createState() => _TalkScreenState();
}

class _TalkScreenState extends State<TalkScreen> implements BackupSource {
  final GlobalKey _messageBarKey = GlobalKey();
  final GlobalKey<NoticeAreaState> _notices = GlobalKey();
  OverlayEntry? _flyingTile;
  bool _warnedAboutVoice = false;
  bool _speechWorks = true;
  _Panel _panel = _Panel.board;

  /// The word the person is being shown the way to.
  WordPlace? _guide;
  bool _editing = false;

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
    if (button.id == _guide?.button.id) setState(() => _guide = null);
    switch (button.action) {
      case ButtonAction.speak:
        _pickWord(button, position);
      case ButtonAction.openFolder:
        vocabulary.openPage(button.targetPageId);
      case ButtonAction.home:
        vocabulary.goHome();
      case ButtonAction.back:
        vocabulary.goBack();
    }
  }

  void _pickWord(AACButton button, Rect position) {
    if (settings.animateWords) _flyToMessage(button, position);
    message.add(button, startNewIfSpoken: settings.newMessageAfterSpeaking);
    if (settings.speakEachWord) _speakWord(button);
  }

  // ── Typing and searching ──────────────────────────────────────────────────

  void _type(String letter) =>
      message.type(letter, startNewIfSpoken: settings.newMessageAfterSpeaking);

  /// Gives a typed word the picture of the same word on the boards.
  void _finishTyping() {
    if (message.typed.isEmpty) return;
    message.finishTyping(vocabulary.index.placeOfWord(message.typed)?.button);
  }

  void _typeSpace() {
    if (message.typed.isEmpty) return;
    _finishTyping();
    if (settings.speakEachWord) _speakWord(message.buttons.last);
  }

  void _pickPrediction(AACButton button, Rect position) {
    if (message.typed.isNotEmpty) message.removeLast();
    _pickWord(button, position);
  }

  List<AACButton> _predictions() {
    final index = vocabulary.index;
    final words = widget.predictor.predict(
      previous: message.previousWord,
      typed: message.typed,
      known: [
        for (final place in index.places)
          if (place.button.action == ButtonAction.speak) place.button.label.en,
      ],
    );
    return [
      for (final word in words)
        index.placeOfWord(word)?.button ??
            AACButton(id: newId('word'), label: LocalizedText(word)),
    ];
  }

  void _showWayTo(WordPlace place) {
    vocabulary.goHome();
    setState(() {
      _panel = _Panel.board;
      _guide = place;
    });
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
    widget.talker.stop();
  }

  Future<void> _speakMessage() async {
    _finishTyping();
    final words = message.buttons;
    final result = await widget.talker.say(words);
    final wasHeard =
        result == SpeechResult.spoken || result == SpeechResult.noEnglishVoice;
    if (wasHeard && identical(words, message.buttons)) message.markSpoken();
    if (wasHeard && settings.learnWords) {
      unawaited(
        widget.predictor
            .learn([for (final word in words) word.label.en])
            .catchError((Object e) => debugPrint('Learning failed: $e')),
      );
    }
    _reportSpeech(result);
  }

  Future<void> _speakWord(AACButton button) async {
    final result = await widget.talker.say([button]);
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

  Future<void> _saving(Future<void> change) async {
    try {
      await change;
    } catch (e) {
      debugPrint('Saving failed: $e');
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
    if (confirmed == true) await _saving(widget.phrases.remove(phrase));
  }

  Future<void> _openSettings() async {
    final passcode = settings.passcode;
    if (passcode != null && !await askForPasscode(context, passcode)) return;
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          settings: widget.settings,
          speech: widget.talker.speech,
          predictor: widget.predictor,
          backup: widget.earlier == null ? null : this,
          onEditBoards: _startEditing,
          onReset: _resetBoards,
        ),
      ),
    );
    _clearOldNotices();
  }

  /// Notices from another screen would cover the bottom row of the board.
  void _clearOldNotices() {
    if (mounted) ScaffoldMessenger.of(context).clearSnackBars();
  }

  void _togglePanel(_Panel panel) {
    _finishTyping();
    setState(() {
      _panel = _panel == panel ? _Panel.board : panel;
      _guide = null;
    });
  }

  void _goBack() {
    if (_panel != _Panel.board) {
      _togglePanel(_Panel.board);
    } else if (_editing && !vocabulary.canGoBack) {
      _stopEditing();
    } else {
      vocabulary.goBack();
    }
  }

  void _goHome() {
    _finishTyping();
    setState(() => _panel = _Panel.board);
    vocabulary.goHome();
  }

  // ── Backup ────────────────────────────────────────────────────────────────

  @override
  Future<BackupContents> collect() async => BackupContents(
    vocabulary: vocabulary.vocabulary,
    phrases: widget.phrases.phrases,
    media: await MediaLibrary.instance.allMedia(),
    symbols: await MediaLibrary.instance.allSymbols(),
  );

  @override
  Future<void> restore(BackupContents contents) async {
    await widget.earlier?.keep(
      vocabulary.vocabulary,
      widget.phrases.phrases,
      always: true,
    );
    // Files first, so no board ever refers to one that isn't there yet.
    await MediaLibrary.instance.addFiles(contents.media, contents.symbols);
    await vocabulary.change(contents.vocabulary);
    await widget.phrases.replaceAll(contents.phrases);
    message.clear();
  }

  @override
  Future<List<EarlierVersion>> earlierVersions() async =>
      await widget.earlier?.list() ?? const [];

  // ── Editing ───────────────────────────────────────────────────────────────

  void _startEditing() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() {
      _editing = true;
      _panel = _Panel.board;
      _guide = null;
    });
  }

  void _stopEditing() => setState(() => _editing = false);

  Future<void> _editGridSize() async {
    final page = vocabulary.currentPage;
    final size = await showDialog<GridSize>(
      context: context,
      builder: (_) => GridSizeDialog(page: page),
    );
    if (size == null) return;
    await _saving(
      vocabulary.change(
        vocabulary.vocabulary.withPage(
          page.copyWith(rows: size.rows, columns: size.columns),
        ),
      ),
    );
  }

  Future<void> _keepVersion() async {
    try {
      await widget.earlier?.keep(
        vocabulary.vocabulary,
        widget.phrases.phrases,
        always: true,
      );
    } catch (e) {
      debugPrint('Keeping an earlier version failed: $e');
    }
  }

  Future<void> _resetBoards() async {
    message.clear();
    await _saving(_keepVersion().then((_) => vocabulary.resetToStarter()));
  }

  Future<void> _editSlot(Slot slot) async {
    final page = vocabulary.currentPage;
    final existing = page.buttonAt(slot.row, slot.column);
    final button =
        existing ??
        AACButton(
          id: newId('button'),
          label: const LocalizedText(''),
          wordType: WordType.noun,
        );
    final coreWords = vocabulary.vocabulary.frozenRow;
    final isCore = coreWords.contains(button.id);
    final edit = await Navigator.of(context).push(
      MaterialPageRoute<ButtonEdit>(
        builder: (_) => ButtonEditor(
          button: button,
          isNew: existing == null,
          isCoreWord: isCore,
          coreWordLocked: isCore && coreWords.length == 1
              ? 'This is the only core word, so it has to stay.'
              : !isCore && coreWords.length >= BoardEditing.maxCoreWords
              ? 'There is only room for ${BoardEditing.maxCoreWords} core '
                    'words. Remove another one first.'
              : null,
        ),
      ),
    );
    if (!mounted) return;
    _clearOldNotices();
    switch (edit) {
      case SaveButtonEdit(button: final saved, :final isCoreWord):
        var boards = existing == null
            ? _addButton(page, slot, saved)
            : vocabulary.vocabulary.changeButton(page.id, saved);
        if (isCoreWord != isCore) {
          boards = boards.setCoreWord(saved.id, isCoreWord);
        }
        await _saving(vocabulary.change(boards));
      case DeleteButtonEdit():
        await _saving(
          vocabulary.change(
            vocabulary.vocabulary.deleteButton(page.id, button.id),
          ),
        );
      case MoveButtonEdit():
        await _moveToFolder(page, button);
      case OpenFolderEdit():
        vocabulary.openPage(button.targetPageId);
      case null:
        break;
    }
  }

  Vocabulary _addButton(BoardPage page, Slot slot, AACButton button) {
    final boards = vocabulary.vocabulary;
    if (button.action != ButtonAction.openFolder) {
      return boards.putButton(page.id, slot, button);
    }
    final inside = BoardPage(
      id: newId('page'),
      name: button.label,
      rows: 7,
      columns: page.columns,
      slots: const [],
      buttons: const {},
    );
    return boards
        .withPage(inside)
        .putButton(page.id, slot, button.copyWith(targetPageId: inside.id));
  }

  Future<void> _moveToFolder(BoardPage page, AACButton button) async {
    final boards = vocabulary.vocabulary;
    // A folder can't be moved into itself or anything inside it.
    final insideItself = button.action == ButtonAction.openFolder
        ? boards.pagesWithin(button.targetPageId!).toSet()
        : const <String>{};
    final target = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Move "${button.label.en}" to'),
        children: [
          for (final id in boards.pagesWithin(boards.homePageId))
            if (id != page.id && !insideItself.contains(id))
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    boards.pages[id]!.name.en,
                    style: const TextStyle(fontSize: 17),
                  ),
                ),
              ),
        ],
      ),
    );
    if (target == null) return;
    final name = boards.pages[target]!.name.en;
    final moved = boards.moveToPage(page.id, button.id, target);
    if (moved == null) {
      _showNotice('$name is full. Make its grid bigger first.');
      return;
    }
    await _saving(vocabulary.change(moved));
    _showNotice('Moved to $name.');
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
        final look = FrameLook.of(context);
        final bar = ListenableBuilder(
          listenable: Listenable.merge([vocabulary, widget.alert.playing]),
          builder: (_, _) => _sideBar(),
        );
        return AnnotatedRegion(
          value:
              (look.isLight
                      ? SystemUiOverlayStyle.dark
                      : SystemUiOverlayStyle.light)
                  .copyWith(statusBarColor: Colors.transparent),
          child: Scaffold(
            backgroundColor: look.frame,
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
                        if (_editing)
                          ListenableBuilder(
                            listenable: vocabulary,
                            builder: (_, _) => EditBar(
                              onUndo: vocabulary.canUndo
                                  ? () => _saving(vocabulary.undo())
                                  : null,
                              onGridSize: _editGridSize,
                              onDone: _stopEditing,
                            ),
                          )
                        else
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
                                  builder: (_, _) => _PageTitle(_title()),
                                ),
                                Expanded(
                                  child: switch (_panel) {
                                    _Panel.board => _board(),
                                    _Panel.phrases => _phrases(),
                                    _Panel.keyboard => _keyboard(),
                                    _Panel.search => _search(),
                                  },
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

  String _title() {
    final guide = _guide;
    return switch (_panel) {
      _Panel.phrases => 'Phrases',
      _Panel.keyboard => 'Keyboard',
      _Panel.search => 'Search',
      _Panel.board when guide != null =>
        'Finding "${guide.button.label.en}": press the button with the ring',
      _Panel.board => vocabulary.currentPage.name.en,
    };
  }

  /// The button to press next on the way to the word being looked for.
  String? get _nextStep => _guide?.nextStep(
    vocabulary.currentPage.id,
    coreWordIds: {for (final word in _shownCoreWords) word.id},
  );

  /// The home page already has these words in their own places.
  List<AACButton> get _shownCoreWords =>
      settings.showCoreWords && !vocabulary.isHome && !_editing
      ? vocabulary.coreWords
      : const [];

  Widget _sideBar() {
    final onBoard = _panel == _Panel.board;
    return SideBar(
      onHome: !onBoard || !vocabulary.isHome ? _goHome : null,
      onBack: !onBoard || vocabulary.canGoBack ? _goBack : null,
      highlightHome: onBoard && _guide != null && _nextStep == null,
      keyboardOpen: _panel == _Panel.keyboard,
      onKeyboard: _editing ? null : () => _togglePanel(_Panel.keyboard),
      searchOpen: _panel == _Panel.search || _guide != null,
      onSearch: _editing
          ? null
          : _guide != null
          ? () => setState(() => _guide = null)
          : () => _togglePanel(_Panel.search),
      phrasesOpen: _panel == _Panel.phrases,
      onPhrases: _editing ? null : () => _togglePanel(_Panel.phrases),
      alertPlaying: widget.alert.playing.value,
      onAlert: _toggleAlert,
      // Press and hold, so it isn't opened by accident while talking.
      onSettingsTap: _editing
          ? null
          : () => _showNotice('Press and hold to open settings.'),
      onSettingsHold: _editing ? null : _openSettings,
    );
  }

  Widget _board() {
    return ListenableBuilder(
      listenable: vocabulary,
      builder: (_, _) => BoardGrid(
        page: vocabulary.currentPage,
        coreWords: _shownCoreWords,
        highlightId: _nextStep,
        onTap: _onButtonTapped,
        editor: _editing
            ? BoardEditor(
                onEdit: _editSlot,
                onMove: (from, to) => _saving(
                  vocabulary.change(
                    vocabulary.vocabulary.swapSlots(
                      vocabulary.currentPage.id,
                      from,
                      to,
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }

  Widget _keyboard() {
    return KeyboardView(
      message: message,
      predict: _predictions,
      onLetter: _type,
      onSpace: _typeSpace,
      onWord: _pickPrediction,
    );
  }

  Widget _search() => SearchView(index: vocabulary.index, onChosen: _showWayTo);

  Widget _phrases() {
    return PhrasesView(
      phrases: widget.phrases,
      message: message,
      onSpeak: _speakPhrase,
      onSave: () => _saving(widget.phrases.add(message.buttons)),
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
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
                color: FrameLook.of(context).onFrame,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
