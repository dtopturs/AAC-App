import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'control_button.dart';
import 'highlight.dart';
import 'localized.dart';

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
    final l10n = context.l10n;
    final buttons = [
      ControlButton(Icons.arrow_back_rounded, l10n.back, onTap: onBack),
      Highlight(
        on: highlightHome,
        child: ControlButton(Icons.home_rounded, l10n.home, onTap: onHome),
      ),
      ControlButton(
        Icons.keyboard_rounded,
        l10n.keyboard,
        selected: keyboardOpen,
        onTap: onKeyboard,
      ),
      ControlButton(
        Icons.search_rounded,
        l10n.search,
        selected: searchOpen,
        onTap: onSearch,
      ),
      ControlButton(
        Icons.favorite_rounded,
        l10n.phrases,
        selected: phrasesOpen,
        onTap: onPhrases,
      ),
      ControlButton(
        Icons.school_rounded,
        l10n.practice,
        selected: practiceOpen,
        onTap: onPractice,
      ),
      ControlButton(
        alertPlaying ? Icons.stop_rounded : Icons.notifications_active_rounded,
        alertPlaying ? l10n.stop : l10n.alert,
        color: AppColors.alert,
        selected: alertPlaying,
        onTap: onAlert,
      ),
      ControlButton(
        Icons.settings_rounded,
        l10n.settings,
        hint: l10n.holdToOpen,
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
