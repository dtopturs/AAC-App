import 'package:flutter/material.dart';

import '../models/aac_models.dart';

abstract final class AppColors {
  /// The dark frame around everything, which makes the tiles stand out.
  static const frame = Color(0xFF33241B);
  static const control = Color(0xFF6E4C33);
  static const speak = Color(0xFF2E7D46);
  static const alert = Color(0xFFB3261E);
  static const highlight = Color(0xFF1565C0);

  static const paper = Color(0xFFFFFFFF);
  static const softPaper = Color(0xFFFAF6F1);
  static const line = Color(0xFFE0D6CB);
  static const text = Color(0xFF1F1713);
  static const quietText = Color(0xFF75665B);

  /// One color per kind of word, so people can find words by color.
  static Color forWordType(WordType type) => switch (type) {
    WordType.pronoun => const Color(0xFFFFE57A),
    WordType.verb => const Color(0xFF8AE6A0),
    WordType.adjective => const Color(0xFF96CDEF),
    WordType.adverb => const Color(0xFFB9DDF3),
    WordType.noun => const Color(0xFFFFD3A0),
    WordType.preposition => const Color(0xFFC3A6D3),
    WordType.question => const Color(0xFFE3DBE8),
    WordType.social => const Color(0xFFF2A4C0),
    WordType.other => const Color(0xFFE6B68C),
  };
}
