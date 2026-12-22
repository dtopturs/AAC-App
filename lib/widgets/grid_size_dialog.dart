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

  String _hiddenMessage(int count) =>
      '$count ${count == 1 ? "button" : "buttons"} will be hidden. '
      'Make the grid bigger to bring them back.';

  @override
  Widget build(BuildContext context) {
    final hidden = widget.page.buttonsOutside(rows, columns);

    return AlertDialog(
      scrollable: true,
      title: Text('${widget.page.name.on(context)} grid size'),
      // Fixed width, with space held for the longest message below, so the
      // buttons don't move under the user's finger when the message changes.
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SizeStepper(
              label: 'Rows',
              value: rows,
              onChanged: (value) => setState(() => rows = value),
            ),
            _SizeStepper(
              label: 'Columns',
              value: columns,
              onChanged: (value) => setState(() => columns = value),
            ),
            const SizedBox(height: 12),
            Stack(
              children: [
                // Invisible: holds space for the longest message.
                Visibility.maintain(
                  visible: false,
                  child: Text(_hiddenMessage(888)),
                ),
                Text(hidden == 0 ? 'All buttons fit.' : _hiddenMessage(hidden)),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop<GridSize>(context, (rows: rows, columns: columns)),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _SizeStepper extends StatelessWidget {
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  const _SizeStepper({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 80, child: Text(label)),
        IconButton(
          tooltip: 'Fewer ${label.toLowerCase()}',
          icon: const Icon(Icons.remove_rounded),
          onPressed: value > 1 ? () => onChanged(value - 1) : null,
        ),
        SizedBox(width: 32, child: Text('$value', textAlign: TextAlign.center)),
        IconButton(
          tooltip: 'More ${label.toLowerCase()}',
          icon: const Icon(Icons.add_rounded),
          onPressed: value < GridSizeDialog.maxSize
              ? () => onChanged(value + 1)
              : null,
        ),
      ],
    );
  }
}
