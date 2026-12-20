import 'package:flutter/material.dart';

import '../models/aac_models.dart';
import 'aac_grid_button.dart';

/// All the buttons of one page, sized to fill the space exactly.
class BoardGrid extends StatelessWidget {
  static const _spacing = 4.0;
  static const _minRowHeight = 40.0;

  final BoardPage page;

  /// Shown as an extra row above the page.
  final List<AACButton> coreWords;
  final void Function(AACButton button, Rect position) onTap;

  const BoardGrid({
    super.key,
    required this.page,
    this.coreWords = const [],
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final rowCount = page.rows + (coreWords.isEmpty ? 0 : 1);
        final smallest = rowCount * (_minRowHeight + _spacing);
        if (constraints.maxHeight >= smallest) return _grid();
        // On a phone the rows would be too small to see, so scroll instead.
        return SingleChildScrollView(
          child: SizedBox(height: smallest, child: _grid()),
        );
      },
    );
  }

  Widget _grid() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        spacing: _spacing,
        children: [
          if (coreWords.isNotEmpty) ...[
            Expanded(child: _row(coreWords)),
            const SizedBox(height: 2),
          ],
          for (var row = 0; row < page.rows; row++)
            Expanded(
              child: _row([
                for (var column = 0; column < page.columns; column++)
                  page.buttonAt(row, column),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _row(List<AACButton?> buttons) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: _spacing,
      children: [for (final button in buttons) Expanded(child: _slot(button))],
    );
  }

  Widget _slot(AACButton? button) {
    if (button == null || button.hidden) return const SizedBox.shrink();
    return AACGridButton(
      key: ValueKey(button.id),
      button: button,
      onTap: (position) => onTap(button, position),
    );
  }
}
