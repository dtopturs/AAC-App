import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'control_button.dart';

/// The controls that stay in the same place on every page.
class SideBar extends StatelessWidget {
  static const width = 92.0;

  final VoidCallback? onHome;
  final VoidCallback? onBack;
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
      ControlButton(Icons.home_rounded, 'Home', onTap: onHome),
      ControlButton(
        Icons.favorite_rounded,
        'Phrases',
        selected: phrasesOpen,
        onTap: onPhrases,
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
