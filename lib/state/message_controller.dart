import 'package:flutter/foundation.dart';

import '../models/aac_models.dart';

/// The words picked so far.
class MessageController extends ChangeNotifier {
  List<AACButton> _buttons = const [];
  bool _spoken = false;

  List<AACButton> get buttons => _buttons;
  bool get isEmpty => _buttons.isEmpty;

  String textIn(String languageCode) =>
      _buttons.map((button) => button.spoken.of(languageCode)).join(' ');

  /// Adds a word. With [startNewIfSpoken], a message that has already been
  /// spoken is replaced instead of added to.
  void add(AACButton button, {bool startNewIfSpoken = false}) {
    if (startNewIfSpoken && _spoken) _buttons = const [];
    _set([..._buttons, button]);
  }

  void markSpoken() => _spoken = true;

  void replace(List<AACButton> buttons) => _set(buttons);

  void removeLast() {
    if (_buttons.isNotEmpty) _set(_buttons.sublist(0, _buttons.length - 1));
  }

  void clear() => _set(const []);

  void _set(List<AACButton> buttons) {
    _buttons = List.unmodifiable(buttons);
    _spoken = false;
    notifyListeners();
  }
}
