import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path_provider/path_provider.dart';

import 'models/aac_models.dart';
import 'models/starter_phrases.dart';
import 'practice/practice_log.dart';
import 'screens/talk_screen.dart';
import 'services/alert_service.dart';
import 'services/backup.dart';
import 'services/board_store.dart';
import 'services/clip_player.dart';
import 'services/file_board_store.dart';
import 'services/media_library.dart';
import 'services/speech_service.dart';
import 'services/talker.dart';
import 'services/vocabulary_format.dart';
import 'services/word_index.dart';
import 'services/word_predictor.dart';
import 'state/message_controller.dart';
import 'state/phrases_controller.dart';
import 'state/settings_controller.dart';
import 'state/vocabulary_controller.dart';
import 'widgets/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PaintingBinding.instance.imageCache.maximumSizeBytes = 50 << 20;

  final folder = kIsWeb ? null : await getApplicationSupportDirectory();
  final media = MediaLibrary.instance = await MediaLibrary.open(folder);
  final store = _openStore(folder);
  final starter = await loadStarterVocabulary();
  final boards = await _loadBoards(store);
  final saved = boards.vocabulary;
  final settings = SettingsController();
  final phrases = PhrasesController();
  final predictor = WordPredictor();
  final practice = PracticeLog();
  final translate = koreanFrom(starter);
  await Future.wait([
    settings.load(),
    phrases.load(
      starters: [
        for (final phrase in starterPhrases(WordIndex(saved ?? starter)))
          phrase.mapButtons(translate),
      ],
      update: translate,
    ),
    predictor.load(),
    practice.load(),
  ]);

  final earlier = folder == null ? null : EarlierVersions(folder);
  if (saved != null && !boards.damaged) {
    // Doesn't hold up opening the app.
    unawaited(
      earlier
          ?.keep(saved, phrases.phrases)
          .catchError((Object e) => debugPrint('Automatic copy failed: $e')),
    );
  }

  runApp(
    AACApp(
      store: store,
      starter: starter,
      saved: saved == null
          ? null
          : updateSavedBoards(saved, starter, hasPicture: media.canShowSymbol),
      boardsDamaged: boards.damaged,
      settings: settings,
      phrases: phrases,
      predictor: predictor,
      practice: practice,
      alert: AlertService(),
      earlier: earlier,
    ),
  );
}

Future<LoadedBoards> _loadBoards(BoardStore store) async {
  try {
    return await store.load();
  } catch (e) {
    // Whatever goes wrong, the app must still open so the person can talk.
    debugPrint('Loading saved boards failed: $e');
    return const LoadedBoards(null, damaged: true);
  }
}

BoardStore _openStore(Directory? folder) {
  final preferences = PrefsBoardStore();
  return folder == null
      ? preferences
      : FileBoardStore(folder, legacy: preferences);
}

/// The vocabulary that ships with the app.
Future<Vocabulary> loadStarterVocabulary() async {
  final text = await rootBundle.loadString('assets/vocab/starter.json');
  return readVocabulary(jsonDecode(text) as Map<String, dynamic>);
}

class AACApp extends StatefulWidget {
  final BoardStore store;
  final Vocabulary starter;
  final Vocabulary? saved;
  final bool boardsDamaged;
  final SettingsController settings;
  final PhrasesController phrases;
  final WordPredictor predictor;
  final PracticeLog practice;
  final AlertService alert;
  final EarlierVersions? earlier;

  const AACApp({
    super.key,
    required this.store,
    required this.starter,
    this.saved,
    this.boardsDamaged = false,
    required this.settings,
    required this.phrases,
    required this.predictor,
    required this.practice,
    required this.alert,
    this.earlier,
  });

  @override
  State<AACApp> createState() => _AACAppState();
}

class _AACAppState extends State<AACApp> {
  late final _vocabulary = VocabularyController(
    store: widget.store,
    starter: widget.starter,
    saved: widget.saved,
  );
  final _message = MessageController();
  late final _talker = Talker(
    SpeechService(() => widget.settings.value),
    ClipPlayer(),
  );

  @override
  void dispose() {
    _talker.stop();
    _talker.clips.dispose();
    _message.dispose();
    _vocabulary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (_, _) => _app(),
    );
  }

  Widget _app() {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'My AAC App',
      locale: Locale(widget.settings.value.language.code),
      supportedLocales: [
        for (final language in AppLanguage.values) Locale(language.code),
      ],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(widget.settings.value),
      home: TalkScreen(
        vocabulary: _vocabulary,
        message: _message,
        settings: widget.settings,
        phrases: widget.phrases,
        predictor: widget.predictor,
        practice: widget.practice,
        talker: _talker,
        alert: widget.alert,
        earlier: widget.earlier,
        boardsDamaged: widget.boardsDamaged,
      ),
    );
  }
}
