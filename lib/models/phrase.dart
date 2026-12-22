import 'aac_models.dart';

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

  Map<String, dynamic> toJson() => {
    'buttons': [for (final button in buttons) button.toJson()],
    if (group != mainGroup) 'group': group,
  };

  /// What is said aloud.
  String textIn(String languageCode) =>
      buttons.map((button) => button.spoken.of(languageCode)).join(' ');
}
