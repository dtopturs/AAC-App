import 'package:flutter/foundation.dart';

import '../models/aac_models.dart';
import '../models/board_editing.dart';

/// The words picked or typed so far.
class MessageController extends ChangeNotifier {
  List<AACButton> _buttons = const [];
  bool _spoken = false;
  String _typed = '';

  List<AACButton> get buttons => _buttons;
  bool get isEmpty => _buttons.isEmpty;

  /// Whether it has been heard since it last changed.
  bool get isSpoken => _spoken;

  /// The word being typed. It is already the last of [buttons].
  String get typed => _typed;

  /// The word before the one that comes next, or '' at the start.
  String get previousWord {
    final done = _typed.isEmpty ? _buttons.length : _buttons.length - 1;
    return done == 0 ? '' : _buttons[done - 1].label.en;
  }

  String textIn(String languageCode) =>
      _buttons.map((button) => button.spoken.of(languageCode)).join(' ');

  /// Adds a word. With [startNewIfSpoken], a message that has already been
  /// spoken is replaced instead of added to.
  void add(AACButton button, {bool startNewIfSpoken = false}) {
    if (startNewIfSpoken && _spoken) _buttons = const [];
    _set([..._buttons, button]);
  }

  /// Adds a letter to the word being typed, or starts one.
  void type(String letter, {bool startNewIfSpoken = false}) {
    if (startNewIfSpoken && _spoken) _buttons = const [];
    final word = _typed + letter;
    _set([
      ..._typed.isEmpty ? _buttons : _withoutLast,
      _typed.isEmpty
          ? AACButton(id: newId('typed'), label: LocalizedText(word))
          : _buttons.last.copyWith(label: LocalizedText(word)),
    ], typed: word);
  }

  /// Takes back one letter, or one word if none is being typed.
  void deleteLetter() {
    if (_typed.length <= 1) return removeLast();
    final word = _typed.substring(0, _typed.length - 1);
    _set([
      ..._withoutLast,
      _buttons.last.copyWith(label: LocalizedText(word)),
    ], typed: word);
  }

  /// Ends the word being typed, replacing it with [button] if given.
  void finishTyping([AACButton? button]) {
    if (_typed.isEmpty) return;
    _set([..._withoutLast, button ?? _buttons.last]);
  }

  /// Call once the message has been heard.
  void markSpoken() {
    _spoken = true;
    _typed = '';
  }

  void replace(List<AACButton> buttons) => _set(buttons);

  void removeLast() {
    if (_buttons.isNotEmpty) _set(_withoutLast);
  }

  void clear() => _set(const []);

  List<AACButton> get _withoutLast => _buttons.sublist(0, _buttons.length - 1);

  void _set(List<AACButton> buttons, {String typed = ''}) {
    _buttons = List.unmodifiable(buttons);
    _typed = typed;
    _spoken = false;
    notifyListeners();
  }
}
