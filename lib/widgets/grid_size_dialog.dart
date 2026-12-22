import 'package:flutter/material.dart';

import '../models/aac_models.dart';
import 'localized.dart';

typedef GridSize = ({int rows, int columns});

/// Lets a helper change how many rows and columns one page has.
class GridSizeDialog extends StatefulWidget {
  static const maxSize = 12;

  final BoardPage page;

  const GridSizeDialog({super.key, required this.page});

  @override
  State<GridSizeDialog> createState() => _GridSizeDialogState();
}

class _GridSizeDialogState extends State<GridSizeDialog> {
  late int rows = widget.page.rows;
  late int columns = widget.page.columns;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final outside = widget.page.buttonsOutside(rows, columns);
    final hidden = outside.length;
    final folders = [
      for (final button in outside)
        if (button.action == ButtonAction.openFolder) button.label.on(context),
    ];
    final hasFolders = widget.page.buttons.values.any(
      (button) => button.action == ButtonAction.openFolder,
    );

    return AlertDialog(
      scrollable: true,
      title: Text(l10n.gridSizeOf(widget.page.name.on(context))),
      // Fixed width, with space held for the longest message below, so the
      // buttons don't move under the user's finger when the message changes.
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SizeStepper(
              label: l10n.rows,
              fewer: l10n.fewerRows,
              more: l10n.moreRows,
              value: rows,
              onChanged: (value) => setState(() => rows = value),
            ),
            _SizeStepper(
              label: l10n.columns,
              fewer: l10n.fewerColumns,
              more: l10n.moreColumns,
              value: columns,
              onChanged: (value) => setState(() => columns = value),
            ),
            const SizedBox(height: 12),
            Stack(
              children: [
                // Invisible: holds space for the longest message.
                Visibility.maintain(
                  visible: false,
                  child: Text(l10n.buttonsHidden(888)),
                ),
                Text(
                  hidden == 0 ? l10n.allButtonsFit : l10n.buttonsHidden(hidden),
                ),
              ],
            ),
            if (hasFolders) ...[
              const SizedBox(height: 8),
              Stack(
                children: [
                  // Invisible: always holds space for three lines.
                  const ExcludeSemantics(child: Text('\n\n')),
                  if (folders.isNotEmpty)
                    Text(
                      l10n.foldersHidden(folders.join(', ')),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop<GridSize>(context, (rows: rows, columns: columns)),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

class _SizeStepper extends StatelessWidget {
  final String label;

  /// Tooltips of the two buttons.
  final String fewer;
  final String more;
  final int value;
  final ValueChanged<int> onChanged;

  const _SizeStepper({
    required this.label,
    required this.fewer,
    required this.more,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 80, child: Text(label)),
        IconButton(
          tooltip: fewer,
          icon: const Icon(Icons.remove_rounded),
          onPressed: value > 1 ? () => onChanged(value - 1) : null,
        ),
        SizedBox(width: 32, child: Text('$value', textAlign: TextAlign.center)),
        IconButton(
          tooltip: more,
          icon: const Icon(Icons.add_rounded),
          onPressed: value < GridSizeDialog.maxSize
              ? () => onChanged(value + 1)
              : null,
        ),
      ],
    );
  }
}
