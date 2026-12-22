import 'aac_models.dart';
import 'korean_phrases.dart';

/// A saved message. Keeps its own copy of the buttons, so it still works after
/// the boards they came from change.
class Phrase {
  /// Where phrases go when no other group is chosen.
  static const mainGroup = 'My phrases';

  final List<AACButton> buttons;

  /// The tab it is shown under.
  final String group;

  const Phrase(this.buttons, {this.group = mainGroup});

  factory Phrase.fromJson(Map<String, dynamic> json) => Phrase([
    for (final button in json['buttons'] as List<dynamic>)
      AACButton.fromJson(button as Map<String, dynamic>),
  ], group: json['group'] as String? ?? mainGroup);

  Phrase mapButtons(AACButton Function(AACButton button)? change) =>
      change == null ? this : Phrase([...buttons.map(change)], group: group);

  Map<String, dynamic> toJson() => {
    'buttons': [for (final button in buttons) button.toJson()],
    if (group != mainGroup) 'group': group,
  };

  /// What is said aloud.
  String textIn(String languageCode) =>
      (languageCode == 'ko' ? _korean : null) ??
      buttons.map((button) => button.spoken.of(languageCode)).join(' ');

  /// The whole sentence in Korean, for phrases that came with the app.
  String? get _korean => koreanPhrases[textIn('en').toLowerCase()];

  /// What to put in the message. A sentence that only exists as a whole becomes
  /// one tile.
  List<AACButton> buttonsIn(String languageCode) {
    final korean = languageCode == 'ko' ? _korean : null;
    if (korean == null) return buttons;
    return [
      AACButton(
        id: 'phrase/$korean',
        label: LocalizedText(textIn('en'), ko: korean),
        picture: buttons.map((button) => button.picture).nonNulls.lastOrNull,
        wordType: WordType.social,
      ),
    ];
  }
}
