import 'aac_models.dart';

/// A saved message. Keeps its own copy of the buttons, so it still works after
/// the boards they came from change.
class Phrase {
  final List<AACButton> buttons;

  const Phrase(this.buttons);

  factory Phrase.fromJson(Map<String, dynamic> json) => Phrase([
    for (final button in json['buttons'] as List<dynamic>)
      AACButton.fromJson(button as Map<String, dynamic>),
  ]);

  Map<String, dynamic> toJson() => {
    'buttons': [for (final button in buttons) button.toJson()],
  };

  /// What is said aloud.
  String textIn(String languageCode) =>
      buttons.map((button) => button.spoken.of(languageCode)).join(' ');
}
