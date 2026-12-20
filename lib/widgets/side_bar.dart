import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'control_button.dart';
import 'highlight.dart';

/// The controls that stay in the same place on every page.
class SideBar extends StatelessWidget {
  static const width = 92.0;

  final VoidCallback? onHome;
  final VoidCallback? onBack;

  /// True when Home is the next step to a word being looked for.
  final bool highlightHome;
  final bool keyboardOpen;
  final VoidCallback? onKeyboard;
  final bool searchOpen;
  final VoidCallback? onSearch;
  final bool practiceOpen;
  final VoidCallback? onPractice;
  final bool phrasesOpen;
  final VoidCallback? onPhrases;
  final bool alertPlaying;
  final VoidCallback onAlert;
  final VoidCallback? onSettingsTap;
  final VoidCallback? onSettingsHold;

  const SideBar({
    super.key,
    required this.onHome,
    required this.onBack,
    required this.highlightHome,
    required this.keyboardOpen,
    required this.onKeyboard,
    required this.searchOpen,
    required this.onSearch,
    required this.practiceOpen,
    required this.onPractice,
    required this.phrasesOpen,
    required this.onPhrases,
    required this.alertPlaying,
    required this.onAlert,
    required this.onSettingsTap,
    required this.onSettingsHold,
  });

  @override
  Widget build(BuildContext context) {
    final buttons = [
      ControlButton(Icons.arrow_back_rounded, 'Back', onTap: onBack),
      Highlight(
        on: highlightHome,
        child: ControlButton(Icons.home_rounded, 'Home', onTap: onHome),
      ),
      ControlButton(
        Icons.keyboard_rounded,
        'Keyboard',
        selected: keyboardOpen,
        onTap: onKeyboard,
      ),
      ControlButton(
        Icons.search_rounded,
        'Search',
        selected: searchOpen,
        onTap: onSearch,
      ),
      ControlButton(
        Icons.favorite_rounded,
        'Phrases',
        selected: phrasesOpen,
        onTap: onPhrases,
      ),
      ControlButton(
        Icons.school_rounded,
        'Practice',
        selected: practiceOpen,
        onTap: onPractice,
      ),
      ControlButton(
        alertPlaying ? Icons.stop_rounded : Icons.notifications_active_rounded,
        alertPlaying ? 'Stop' : 'Alert',
        color: AppColors.alert,
        selected: alertPlaying,
        onTap: onAlert,
      ),
      ControlButton(
        Icons.settings_rounded,
        'Settings',
        hint: 'Press and hold to open',
        onTap: onSettingsTap,
        onLongPress: onSettingsHold,
      ),
    ];
    return SizedBox(
      width: width,
      child: Column(
        spacing: 5,
        children: [for (final button in buttons) Expanded(child: button)],
      ),
    );
  }
}
