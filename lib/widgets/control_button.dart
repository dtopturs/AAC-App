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
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const ControlButton(
    this.icon,
    this.label, {
    super.key,
    this.hint,
    this.color,
    this.selected,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isOn = selected ?? false;
    final color = this.color ?? FrameLook.of(context).control;
    final foreground = isOn ? color : Colors.white;
    return Semantics(
      button: true,
      enabled: onTap != null,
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
            opacity: onTap == null ? 0.4 : 1,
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
