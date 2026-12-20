import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'models/aac_models.dart';
import 'screens/talk_screen.dart';
import 'services/alert_service.dart';
import 'services/board_store.dart';
import 'services/file_board_store.dart';
import 'services/speech_service.dart';
import 'services/vocabulary_format.dart';
import 'state/message_controller.dart';
import 'state/phrases_controller.dart';
import 'state/settings_controller.dart';
import 'state/vocabulary_controller.dart';
import 'widgets/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PaintingBinding.instance.imageCache.maximumSizeBytes = 50 << 20;

  final store = await _openStore();
  final starter = await loadStarterVocabulary();
  final boards = await _loadBoards(store);
  final saved = boards.vocabulary;
  final settings = SettingsController();
  final phrases = PhrasesController();
  await Future.wait([settings.load(), phrases.load()]);

  runApp(
    AACApp(
      store: store,
      starter: starter,
      saved: saved == null ? null : updateSavedBoards(saved, starter),
      boardsDamaged: boards.damaged,
      settings: settings,
      phrases: phrases,
      alert: AlertService(),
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

Future<BoardStore> _openStore() async {
  final preferences = PrefsBoardStore();
  if (kIsWeb) return preferences;
  return FileBoardStore(
    await getApplicationSupportDirectory(),
    legacy: preferences,
  );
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
  final AlertService alert;

  const AACApp({
    super.key,
    required this.store,
    required this.starter,
    this.saved,
    this.boardsDamaged = false,
    required this.settings,
    required this.phrases,
    required this.alert,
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
  late final _speech = SpeechService(() => widget.settings.value);

  @override
  void dispose() {
    _speech.stop();
    _message.dispose();
    _vocabulary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'My AAC App',
      theme: buildAppTheme(),
      home: TalkScreen(
        vocabulary: _vocabulary,
        message: _message,
        settings: widget.settings,
        phrases: widget.phrases,
        speech: _speech,
        alert: widget.alert,
        boardsDamaged: widget.boardsDamaged,
      ),
    );
  }
}
