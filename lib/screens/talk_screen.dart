import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/aac_models.dart';
import '../models/board_editing.dart';
import '../models/phrase.dart';
import '../models/settings.dart';
import '../practice/activities.dart';
import '../practice/practice_controller.dart';
import '../practice/practice_log.dart';
import '../practice/practice_panel.dart';
import '../practice/practice_screen.dart';
import '../practice/practice_views.dart';
import '../services/alert_service.dart';
import '../services/backup.dart';
import '../services/media_library.dart';
import '../services/sentence.dart';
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
import '../widgets/localized.dart';
import '../widgets/message_bar.dart';
import '../widgets/notice.dart';
import '../widgets/passcode_dialog.dart';
import '../widgets/phrase_dialog.dart';
import '../widgets/phrases_view.dart';
import '../widgets/search_view.dart';
import '../widgets/side_bar.dart';
import 'button_editor.dart';
import 'settings_screen.dart';

/// What is shown below the message.
enum _Panel { board, phrases, keyboard, search, practice }

/// The main screen: the message being built, above the board.
class TalkScreen extends StatefulWidget {
  final VocabularyController vocabulary;
  final MessageController message;
  final SettingsController settings;
  final PhrasesController phrases;
  final WordPredictor predictor;
  final PracticeLog practice;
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
    required this.practice,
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
  final _voiceWarnings = <SpeechResult>{};
  bool _speechWorks = true;
  _Panel _panel = _Panel.board;

  /// The word the person is being shown the way to.
  WordPlace? _guide;

  late final PracticeController _practice = PracticeController(
    vocabulary: vocabulary,
    message: message,
    talker: widget.talker,
    settings: widget.settings,
    log: widget.practice,
    onSpeech: _reportSpeech,
    // What they just said is still being spoken, so let it finish.
    onLeave: () => _endPractice(stopTalking: false),
    onFinished: () => setState(() => _panel = _Panel.practice),
    onAsk: () => setState(() => _guide = null),
  );
  bool _editing = false;

  VocabularyController get vocabulary => widget.vocabulary;
  MessageController get message => widget.message;
  Settings get settings => widget.settings.value;

  @override
  void initState() {
    super.initState();
    if (widget.boardsDamaged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showNotice(context.l10n.boardsDamaged);
      });
    }
  }

  @override
  void dispose() {
    _removeFlyingTile();
    _practice.dispose();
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
    final saying = settings.speakEachWord ? _speakWord(button) : null;
    _practice.onPicked([button], saying: saying);
  }

  // ── Typing and searching ──────────────────────────────────────────────────

  void _type(String letter) =>
      message.type(letter, startNewIfSpoken: settings.newMessageAfterSpeaking);

  /// Gives a typed word the picture of the same word on the boards.
  void _finishTyping() {
    if (message.typed.isEmpty) return;
    message.finishTyping(vocabulary.index.buttonForTyped(message.typed));
  }

  void _typeSpace() {
    if (message.typed.isEmpty) return;
    _finishTyping();
    final word = message.buttons.last;
    final saying = settings.speakEachWord ? _speakWord(word) : null;
    _practice.onPicked([word], saying: saying);
  }

  void _pickPrediction(AACButton button, Rect position) {
    if (message.typed.isNotEmpty) message.removeLast();
    _pickWord(button, position);
  }

  List<AACButton> _predictions() {
    final index = vocabulary.index;
    final language = languageOf(message.typed, settings.language);
    final words = widget.predictor.predict(
      previous: message.previousWord(language.code),
      typed: message.typed,
      language: language,
      known: [
        for (final place in index.places)
          if (place.button.action == ButtonAction.speak)
            place.button.label.of(language.code),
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
    if (_practice.isOn) _practice.openBoard();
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
    if (message.isEmpty) return;
    _finishTyping();
    final words = message.buttons;
    final result = await widget.talker.say(words);
    if (result.wasHeard && identical(words, message.buttons)) {
      message.markSpoken();
    }
    if (result.wasHeard && settings.learnWords && !_practice.isOn) {
      unawaited(
        widget.predictor
            .learn([
              for (final word in words) word.label.of(settings.language.code),
            ])
            .catchError((Object e) => debugPrint('Learning failed: $e')),
      );
    }
    _reportSpeech(result);
    // Practice also works while speech doesn't.
    if (result != SpeechResult.replaced) _practice.onSpoken(words);
  }

  Future<void> _speakWord(AACButton button) async {
    final result = await widget.talker.say([button]);
    // One warning is enough while picking words. Speak always warns.
    if (result == SpeechResult.failed && !_speechWorks) return;
    _reportSpeech(result);
  }

  void _speakPhrase(Phrase phrase) {
    message.replace(phrase.buttonsIn(settings.language.code));
    _speakMessage();
  }

  void _reportSpeech(SpeechResult result) {
    if (result == SpeechResult.replaced) return;
    _speechWorks = result != SpeechResult.failed;
    if (!mounted) return;
    switch (result) {
      case SpeechResult.spoken || SpeechResult.replaced:
        break;
      case SpeechResult.noEnglishVoice:
        if (!_voiceWarnings.add(result)) return;
        _showNotice(context.l10n.noEnglishVoice);
      case SpeechResult.noKoreanVoice:
        if (!_voiceWarnings.add(result)) return;
        _showNotice(context.l10n.noKoreanVoice);
      case SpeechResult.failed:
        _showNotice(context.l10n.speakFailed);
    }
  }

  Future<void> _toggleAlert() async {
    if (widget.alert.playing.value) return widget.alert.stop();
    final l10n = context.l10n;
    if (!await widget.alert.play()) _showNotice(l10n.alertFailed);
  }

  /// Returns whether it was saved.
  Future<bool> _saving(Future<void> change) async {
    try {
      await change;
      return true;
    } catch (e) {
      debugPrint('Saving failed: $e');
      if (mounted) _showNotice(context.l10n.changeNotSaved);
      return false;
    }
  }

  /// Changes [phrase], or adds a new one if it is null.
  Future<void> _editPhrase(Phrase? phrase, String group) async {
    final phrases = widget.phrases;
    final edit = await showDialog<PhraseEdit>(
      context: context,
      builder: (_) => PhraseDialog(
        phrase: phrase,
        group: group,
        groups: phrases.groups,
        wordsIn: vocabulary.index.wordsIn,
        onListen: _listen,
      ),
    );
    switch (edit) {
      case SavePhraseEdit(phrase: final saved) when phrase == null:
        await _saving(phrases.add(saved.buttons, group: saved.group));
      case SavePhraseEdit(phrase: final saved):
        await _saving(phrases.change(phrase!, saved));
      case DeletePhraseEdit() when phrase != null:
        await _deletePhrase(phrase);
      case DeletePhraseEdit() || null:
        break;
    }
  }

  /// Lets a helper hear something without putting it in the message.
  Future<void> _listen(List<AACButton> buttons) async =>
      _reportSpeech(await widget.talker.say(buttons));

  Future<void> _deletePhrase(Phrase phrase) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.deletePhraseTitle),
        content: Text(phrase.textIn(settings.language.code)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.delete),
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
          onPractice: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PracticeProgressScreen(
                log: widget.practice,
                index: vocabulary.index,
              ),
            ),
          ),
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

  /// Leaving the summary in any way brings back the message from before.
  void _leaveSummary() {
    if (_practice.isFinished) _endPractice();
  }

  void _togglePanel(_Panel panel) {
    _leaveSummary();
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
    _leaveSummary();
    _finishTyping();
    setState(() => _panel = _Panel.board);
    vocabulary.goHome();
  }

  // ── Practice ──────────────────────────────────────────────────────────────

  void _startPractice(ActivityKind? kind) {
    if (!_practice.start(kind)) {
      _showNotice(context.l10n.practiceNoWords);
      return;
    }
    setState(() => _panel = _Panel.board);
  }

  /// Goes back to talking, whether or not the round was finished.
  void _endPractice({bool stopTalking = true}) {
    if (_practice.isOn) _showNotice(context.l10n.practiceStopped);
    _practice.end(stopTalking: stopTalking);
    setState(() {
      _guide = null;
      _panel = _Panel.board;
    });
  }

  // ── Backup ────────────────────────────────────────────────────────────────

  @override
  Future<BackupContents> collect() async => BackupContents(
    vocabulary: vocabulary.vocabulary,
    phrases: widget.phrases.phrases,
    media: await MediaLibrary.instance.allMedia(),
    symbols: await MediaLibrary.instance.allSymbols(),
    // A passcode stays with its device.
    settings: settings.copyWith(passcode: () => null).toJson(),
    practice: widget.practice.toJson(),
    learned: widget.predictor.toJson(),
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
    final phrasesBefore = widget.phrases.phrases;
    final settingsBefore = settings;
    final practiceBefore = widget.practice.toJson();
    final learnedBefore = widget.predictor.toJson();
    try {
      await vocabulary.change(contents.vocabulary);
      await widget.phrases.replaceAll(contents.phrases);
      // Only whole backups have these. Earlier versions leave them alone.
      if (contents.settings case final saved?) {
        await widget.settings.update(
          Settings.fromJson(saved)
              .copyWith(passcode: () => settingsBefore.passcode),
        );
      }
      if (contents.practice case final saved?) {
        await widget.practice.replaceAll(saved);
      }
      if (contents.learned case final saved?) {
        await widget.predictor.replaceAll(saved);
      }
    } catch (_) {
      // All or nothing: show and keep what was there before.
      await _ignoreErrors(vocabulary.undo());
      await _ignoreErrors(widget.phrases.replaceAll(phrasesBefore));
      await _ignoreErrors(widget.settings.update(settingsBefore));
      await _ignoreErrors(widget.practice.replaceAll(practiceBefore));
      await _ignoreErrors(widget.predictor.replaceAll(learnedBefore));
      rethrow;
    }
    message.clear();
  }

  Future<void> _ignoreErrors(Future<void> work) async {
    try {
      await work;
    } catch (e) {
      debugPrint('Putting back the old version failed: $e');
    }
  }

  @override
  Future<List<EarlierVersion>> earlierVersions() async =>
      await widget.earlier?.list() ?? const [];

  // ── Editing ───────────────────────────────────────────────────────────────

  void _startEditing() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    if (_practice.session != null) _endPractice();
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

  /// Returns whether the original boards are back. Nothing is deleted unless a
  /// copy was kept first.
  Future<bool> _resetBoards() async {
    try {
      await widget.earlier?.keep(
        vocabulary.vocabulary,
        widget.phrases.phrases,
        always: true,
      );
      await vocabulary.resetToStarter();
    } catch (e) {
      debugPrint('Resetting failed: $e');
      return false;
    }
    message.clear();
    return true;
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
          onListen: (button) => _listen([button]),
          isCoreWord: isCore,
          coreWordLocked: isCore && coreWords.length == 1
              ? context.l10n.onlyCoreWord
              : !isCore && coreWords.length >= BoardEditing.maxCoreWords
              ? context.l10n.coreWordsFull(BoardEditing.maxCoreWords)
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
        final boards = vocabulary.vocabulary.deleteButton(page.id, button.id);
        if (boards.frozenRow.isEmpty && coreWords.isNotEmpty) {
          _showNotice(context.l10n.lastCoreWord);
          return;
        }
        await _saving(vocabulary.change(boards));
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
    final l10n = context.l10n;
    final target = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.moveTo(button.label.on(context))),
        children: [
          for (final id in boards.pagesWithin(boards.homePageId))
            if (id != page.id && !insideItself.contains(id))
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    boards.pages[id]!.name.on(context),
                    style: const TextStyle(fontSize: 17),
                  ),
                ),
              ),
        ],
      ),
    );
    if (target == null) return;
    final name = boards.pages[target]!.name.of(settings.language.code);
    final moved = boards.moveToPage(page.id, button.id, target);
    if (moved == null) {
      _showNotice(l10n.folderFull(name));
      return;
    }
    await _saving(vocabulary.change(moved));
    _showNotice(l10n.movedTo(name));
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

  late final _screenChanges = Listenable.merge([widget.settings, _practice]);

  Widget _screen() {
    return ListenableBuilder(
      listenable: _screenChanges,
      builder: (context, _) {
        final look = FrameLook.of(context);
        final bar = ListenableBuilder(
          listenable: Listenable.merge([
            vocabulary,
            widget.alert.playing,
            if (_practice.isOn) message,
          ]),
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
                          ListenableBuilder(
                            listenable: message,
                            builder: (_, _) => MessageBar(
                              key: _messageBarKey,
                              message: message,
                              onDeleteLast: message.removeLast,
                              onClear: _clearMessage,
                              onSpeak: _speakMessage,
                              highlightSpeak: _practice.speakIsNext,
                            ),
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
                                    _Panel.practice => _practicePanel(),
                                    _ when _practice.isOn => _practiceRound(),
                                    _ => _content(),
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
    final l10n = context.l10n;
    return switch (_panel) {
      _Panel.phrases => l10n.phrases,
      _Panel.keyboard => l10n.keyboard,
      _Panel.search => l10n.search,
      _Panel.practice => l10n.practice,
      _Panel.board when guide != null => l10n.finding(
        guide.button.label.of(settings.language.code),
      ),
      _Panel.board when _practice.isOn && !_practice.usesBoard =>
        (_practice.session!.step.place?.title ??
                _practice.session!.step.kind.title)
            .of(settings.language.code),
      _Panel.board => vocabulary.currentPage.name.of(settings.language.code),
    };
  }

  /// The button to press next on the way to the word being looked for.
  String? get _nextStep => (_guide ?? _practice.wayTo)?.nextStep(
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
      highlightHome:
          onBoard && (_guide ?? _practice.wayTo) != null && _nextStep == null,
      keyboardOpen: _panel == _Panel.keyboard,
      onKeyboard: _editing ? null : () => _togglePanel(_Panel.keyboard),
      searchOpen: _panel == _Panel.search || _guide != null,
      onSearch: _editing
          ? null
          : _guide != null
          ? () => setState(() => _guide = null)
          : () => _togglePanel(_Panel.search),
      practiceOpen: _panel == _Panel.practice || _practice.session != null,
      onPractice: _editing
          ? null
          : _practice.session != null
          ? _endPractice
          : _openPractice,
      phrasesOpen: _panel == _Panel.phrases,
      onPhrases: _editing ? null : () => _togglePanel(_Panel.phrases),
      alertPlaying: widget.alert.playing.value,
      onAlert: _toggleAlert,
      // Press and hold, so it isn't opened by accident while talking.
      onSettingsTap: _editing
          ? null
          : () => _showNotice(context.l10n.holdToOpenSettings),
      onSettingsHold: _editing ? null : _openSettings,
    );
  }

  Widget _board() {
    return ListenableBuilder(
      // During practice, the next step also depends on the message.
      listenable: _practice.isOn
          ? Listenable.merge([vocabulary, message])
          : vocabulary,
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

  Widget _content() => switch (_panel) {
    _Panel.board || _Panel.practice => _board(),
    _Panel.phrases => _phrases(),
    _Panel.keyboard => _keyboard(),
    _Panel.search => _search(),
  };

  void _openPractice() {
    unawaited(_practice.prepare());
    _togglePanel(_Panel.practice);
  }

  /// The turtle's stage, above the board or large pictures.
  Widget _practiceRound() {
    final showsPictures = _panel == _Panel.board && !_practice.usesBoard;
    final inScene =
        showsPictures && _practice.session!.step.kind == ActivityKind.dayOut;
    return LayoutBuilder(
      builder: (_, constraints) => Column(
        children: [
          PracticeStage(
            _practice,
            height: PracticeStage.heightFor(constraints.maxHeight),
            hasTurtle: !inScene,
          ),
          Expanded(
            child: showsPictures ? PracticeChoices(_practice) : _content(),
          ),
        ],
      ),
    );
  }

  Widget _practicePanel() => PracticePanel(
    practice: _practice,
    onStart: _startPractice,
    onDone: _endPractice,
  );

  Widget _search() => SearchView(index: vocabulary.index, onChosen: _showWayTo);

  Widget _phrases() {
    return PhrasesView(
      phrases: widget.phrases,
      message: message,
      onSpeak: _speakPhrase,
      onSave: (group) async {
        final l10n = context.l10n;
        if (await _saving(widget.phrases.add(message.buttons, group: group))) {
          _showNotice(l10n.savedInGroup(l10n.groupName(group)));
        }
      },
      onEdit: _editPhrase,
      onMove: (phrase, by, group) =>
          _saving(widget.phrases.move(phrase, by, group: group)),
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
