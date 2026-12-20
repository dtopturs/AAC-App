import 'package:flutter/material.dart';

import 'frame_look.dart';

/// A button that controls the app, as opposed to one that says a word.
class ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? hint;

  /// Null means the usual color for controls.
  final Color? color;
  final bool? selected;

  /// Whether it looks usable. Taps are passed on either way, so one that comes
  /// before the screen has caught up is not lost.
  final bool? looksEnabled;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const ControlButton(
    this.icon,
    this.label, {
    super.key,
    this.hint,
    this.color,
    this.selected,
    this.looksEnabled,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isOn = selected ?? false;
    final enabled = looksEnabled ?? onTap != null;
    final color = this.color ?? FrameLook.of(context).control;
    final foreground = isOn ? color : Colors.white;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      hint: hint,
      child: Material(
        color: isOn ? Colors.white : color,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(6),
          child: Opacity(
            opacity: enabled ? 1 : 0.4,
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    spacing: 3,
                    children: [
                      Icon(icon, size: 34, color: foreground),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: foreground,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
