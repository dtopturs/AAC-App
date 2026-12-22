import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';
import '../models/aac_models.dart';
import '../models/phrase.dart';

extension LocalizedOnScreen on LocalizedText {
  /// The text in the app's language.
  String on(BuildContext context) =>
      of(Localizations.localeOf(context).languageCode);
}

extension AppText on BuildContext {
  /// The app's own words, from lib/l10n.
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// The groups that came with the app are saved by their English names. Groups
/// someone made keep the name they were given.
extension PhraseGroupNames on AppLocalizations {
  Map<String, String> get _groups => {
    Phrase.mainGroup: groupMine,
    'Help': groupHelpPhrases,
    'Every day': groupEveryDay,
    'Meeting people': groupMeeting,
  };

  /// How the saved [group] is shown.
  String groupName(String group) => _groups[group] ?? group;

  /// How a group that is shown as [name] is saved.
  String savedGroup(String name) => _groups.entries
      .firstWhere(
        (entry) => entry.value == name,
        orElse: () => MapEntry(name, name),
      )
      .key;
}
