import 'package:flutter/material.dart';

import '../models/settings.dart';
import 'app_colors.dart';
import 'frame_look.dart';

/// The look of settings, dialogs and notices.
ThemeData buildAppTheme(Settings settings) {
  final colors = ColorScheme.fromSeed(
    seedColor: AppColors.control,
    primary: AppColors.control,
    surface: AppColors.paper,
  );
  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(8),
  );
  return ThemeData(
    extensions: [FrameLook.from(settings)],
    colorScheme: colors,
    scaffoldBackgroundColor: AppColors.softPaper,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.frame,
      foregroundColor: Colors.white,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.paper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: rounded,
        minimumSize: const Size(64, 48),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: rounded,
        minimumSize: const Size(64, 48),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.paper,
      contentTextStyle: const TextStyle(fontSize: 16, color: AppColors.text),
      shape: rounded,
    ),
  );
}
