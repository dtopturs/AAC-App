import 'package:flutter/widgets.dart';

import '../models/aac_models.dart';

extension LocalizedOnScreen on LocalizedText {
  /// The text in the app's language.
  String on(BuildContext context) =>
      of(Localizations.localeOf(context).languageCode);
}
