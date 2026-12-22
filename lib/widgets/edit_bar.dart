import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'control_button.dart';
import 'localized.dart';
import 'message_bar.dart';

/// Takes the place of the message while boards are being edited.
class EditBar extends StatelessWidget {
  final VoidCallback? onUndo;
  final VoidCallback onGridSize;
  final VoidCallback onDone;

  const EditBar({
    super.key,
    required this.onUndo,
    required this.onGridSize,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    Widget sized(Widget child) =>
        SizedBox(width: MessageBar.buttonWidth, child: child);
    return SizedBox(
      height: MessageBar.height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 5,
        children: [
          Expanded(
            child: Container(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4D6),
                borderRadius: BorderRadius.circular(6),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  context.l10n.editingHelp,
                  style: const TextStyle(fontSize: 17, color: AppColors.text),
                ),
              ),
            ),
          ),
          sized(
            ControlButton(Icons.undo_rounded, context.l10n.undo, onTap: onUndo),
          ),
          sized(
            ControlButton(
              Icons.grid_view_rounded,
              context.l10n.gridSize,
              onTap: onGridSize,
            ),
          ),
          sized(
            ControlButton(
              Icons.check_rounded,
              context.l10n.done,
              color: AppColors.speak,
              onTap: onDone,
            ),
          ),
        ],
      ),
    );
  }
}
