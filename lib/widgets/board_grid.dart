import 'package:flutter/material.dart';

import '../models/aac_models.dart';
import '../models/board_editing.dart';
import 'aac_grid_button.dart';
import 'app_colors.dart';
import 'frame_look.dart';
import 'highlight.dart';
import 'localized.dart';

/// What happens on the board while it is being edited.
class BoardEditor {
  final ValueChanged<Slot> onEdit;
  final void Function(Slot from, Slot to) onMove;

  const BoardEditor({required this.onEdit, required this.onMove});
}

/// All the buttons of one page, sized to fill the space exactly.
class BoardGrid extends StatelessWidget {
  static const _spacing = 4.0;
  static const _minRowHeight = 40.0;

  final BoardPage page;

  /// Shown as an extra row above the page.
  final List<AACButton> coreWords;
  final void Function(AACButton button, Rect position) onTap;

  /// The button to draw attention to, if any.
  final String? highlightId;

  /// Not null while the board is being edited.
  final BoardEditor? editor;

  const BoardGrid({
    super.key,
    required this.page,
    this.coreWords = const [],
    required this.onTap,
    this.highlightId,
    this.editor,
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
            Expanded(
              child: _row([for (final word in coreWords) _button(word)]),
            ),
            const SizedBox(height: 2),
          ],
          for (var row = 0; row < page.rows; row++)
            Expanded(
              child: _row([
                for (var column = 0; column < page.columns; column++)
                  _slot(row, column),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _row(List<Widget> slots) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: _spacing,
      children: [for (final slot in slots) Expanded(child: slot)],
    );
  }

  Widget _slot(int row, int column) {
    final button = page.buttonAt(row, column);
    final editor = this.editor;
    if (editor != null) {
      return _EditableSlot(
        slot: (row: row, column: column),
        button: button,
        editor: editor,
      );
    }
    if (button == null || button.hidden) return const SizedBox.shrink();
    return _button(button);
  }

  Widget _button(AACButton button) {
    return Highlight(
      key: ValueKey(button.id),
      on: button.id == highlightId,
      child: AACGridButton(
        button: button,
        onTap: (position) => onTap(button, position),
      ),
    );
  }
}

/// A place on the board that can be tapped to change it, or dragged to move it.
class _EditableSlot extends StatelessWidget {
  final Slot slot;
  final AACButton? button;
  final BoardEditor editor;

  const _EditableSlot({
    required this.slot,
    required this.button,
    required this.editor,
  });

  @override
  Widget build(BuildContext context) {
    return DragTarget<Slot>(
      onWillAcceptWithDetails: (details) => details.data != slot,
      onAcceptWithDetails: (details) => editor.onMove(details.data, slot),
      builder: (context, candidates, _) {
        final content = _content(context);
        final isTarget = candidates.isNotEmpty;
        return DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            border: isTarget
                ? Border.all(color: AppColors.highlight, width: 4)
                : null,
          ),
          child: content,
        );
      },
    );
  }

  Widget _content(BuildContext context) {
    final button = this.button;
    if (button == null) {
      return Semantics(
        button: true,
        label: context.l10n.emptySlot(slot.row + 1, slot.column + 1),
        child: Material(
          color: FrameLook.of(context).onFrame.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(5),
          child: InkWell(
            onTap: () => editor.onEdit(slot),
            child: Center(
              child: Icon(
                Icons.add_rounded,
                color: FrameLook.of(context).onFrame.withValues(alpha: 0.6),
              ),
            ),
          ),
        ),
      );
    }
    final tile = Stack(
      fit: StackFit.expand,
      children: [
        Opacity(opacity: button.hidden ? 0.35 : 1, child: AACTile(button)),
        Align(
          alignment: Alignment.topRight,
          child: Icon(
            button.hidden ? Icons.visibility_off_rounded : Icons.edit_rounded,
            size: 16,
            color: AppColors.text,
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) => LongPressDraggable<Slot>(
        data: slot,
        delay: const Duration(milliseconds: 300),
        feedback: SizedBox.fromSize(
          size: constraints.biggest,
          child: Material(
            color: Colors.transparent,
            child: Opacity(opacity: 0.9, child: AACTile(button)),
          ),
        ),
        childWhenDragging: Opacity(opacity: 0.25, child: tile),
        child: Semantics(
          button: true,
          hint: context.l10n.changeThisButton,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => editor.onEdit(slot),
            child: tile,
          ),
        ),
      ),
    );
  }
}
