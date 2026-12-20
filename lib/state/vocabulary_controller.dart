import 'package:flutter/foundation.dart';

import '../models/aac_models.dart';
import '../services/board_store.dart';
import '../services/word_index.dart';

/// Holds the vocabulary and which page is open, and saves every change.
class VocabularyController extends ChangeNotifier {
  final BoardStore _store;

  /// The vocabulary that ships with the app.
  final Vocabulary _starter;

  Vocabulary _vocabulary;
  String _currentPageId;
  final List<String> _history = [];

  /// Earlier versions of the boards, newest last.
  final List<Vocabulary> _undo = [];
  static const _maxUndo = 20;

  /// The last storage operation. Each one waits for the one before it.
  Future<void> _lastWrite = Future.value();

  VocabularyController({
    required this._store,
    required this._starter,
    Vocabulary? saved,
  }) : _vocabulary = saved ?? _starter,
       _currentPageId = (saved ?? _starter).homePageId;

  Vocabulary get vocabulary => _vocabulary;
  BoardPage get currentPage => _vocabulary.pages[_currentPageId]!;
  bool get canGoBack => _history.isNotEmpty;
  bool get isHome => _currentPageId == _vocabulary.homePageId;

  WordIndex? _index;
  Vocabulary? _indexed;

  /// Where every word is. Worked out again only after the boards change.
  WordIndex get index {
    if (!identical(_indexed, _vocabulary)) {
      _indexed = _vocabulary;
      _index = WordIndex(_vocabulary);
    }
    return _index!;
  }

  /// The words that stay visible in every folder.
  List<AACButton> get coreWords {
    final wanted = _vocabulary.frozenRow;
    if (wanted.isEmpty) return const [];
    final found = <String, AACButton>{};
    for (final page in _vocabulary.pages.values) {
      for (final id in wanted) {
        final button = page.buttons[id];
        if (button != null && !button.hidden) found[id] = button;
      }
    }
    return [for (final id in wanted) ?found[id]];
  }

  void openPage(String? pageId) {
    if (pageId == _currentPageId || !_vocabulary.pages.containsKey(pageId)) {
      return;
    }
    _history.add(_currentPageId);
    _currentPageId = pageId!;
    notifyListeners();
  }

  void goBack() {
    if (_history.isEmpty) return;
    _currentPageId = _history.removeLast();
    notifyListeners();
  }

  void goHome() {
    _history.clear();
    _currentPageId = _vocabulary.homePageId;
    notifyListeners();
  }

  bool get canUndo => _undo.isNotEmpty;

  /// Shows the change right away. The future fails if it couldn't be saved.
  Future<void> change(Vocabulary updated) {
    _undo.add(_vocabulary);
    if (_undo.length > _maxUndo) _undo.removeAt(0);
    return _show(updated);
  }

  /// Takes back the last change.
  Future<void> undo() async {
    if (_undo.isNotEmpty) await _show(_undo.removeLast());
  }

  Future<void> _show(Vocabulary updated) {
    _vocabulary = updated;
    _history.removeWhere((id) => !updated.pages.containsKey(id));
    if (!updated.pages.containsKey(_currentPageId)) {
      _currentPageId = _history.isEmpty
          ? updated.homePageId
          : _history.removeLast();
    }
    notifyListeners();
    return _write(() => _store.save(updated));
  }

  Future<void> resetToStarter() async {
    await _write(_store.clear);
    _undo.clear();
    _vocabulary = _starter;
    goHome();
  }

  Future<void> _write(Future<void> Function() operation) {
    final result = _lastWrite.then((_) => operation());
    _lastWrite = result.catchError((_) {});
    return result;
  }
}
