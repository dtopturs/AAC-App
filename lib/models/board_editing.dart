import 'dart:math';

import 'aac_models.dart';

/// A place on a page.
typedef Slot = ({int row, int column});

/// Changes to boards. Each returns a new vocabulary and leaves the old one as
/// it was, which is what makes undo possible.
extension BoardEditing on Vocabulary {
  /// The most core words that fit in one row.
  static const maxCoreWords = 12;

  /// Puts [button] at [slot], replacing what was there.
  Vocabulary putButton(String pageId, Slot slot, AACButton button) {
    final page = pages[pageId]!;
    final slots = page.slotsCovering(slot);
    final replaced = slots[slot.row][slot.column];
    slots[slot.row][slot.column] = button.id;
    return withPage(
      page.copyWith(
        slots: slots,
        buttons: {...page.buttons, button.id: button}
          ..removeWhere((id, _) => id == replaced && id != button.id),
      ),
    );
  }

  /// Replaces the button that has the same id. A folder's page is renamed with
  /// it.
  Vocabulary changeButton(String pageId, AACButton button) {
    final page = pages[pageId]!;
    final changed = withPage(
      page.copyWith(buttons: {...page.buttons, button.id: button}),
    );
    final target = changed.pages[button.targetPageId];
    return button.action == ButtonAction.openFolder && target != null
        ? changed.withPage(target.copyWith(name: button.label))
        : changed;
  }

  /// Swaps two places on a page. Either may be empty.
  Vocabulary swapSlots(String pageId, Slot from, Slot to) {
    final page = pages[pageId]!;
    final slots = page.slotsCovering((
      row: max(from.row, to.row),
      column: max(from.column, to.column),
    ));
    final moved = slots[from.row][from.column];
    slots[from.row][from.column] = slots[to.row][to.column];
    slots[to.row][to.column] = moved;
    return withPage(page.copyWith(slots: slots));
  }

  /// Moves a button to the first free place of another page. Null if that page
  /// is full.
  Vocabulary? moveToPage(String fromId, String buttonId, String toId) {
    final to = pages[toId]!;
    final button = pages[fromId]!.buttons[buttonId]!;
    for (var row = 0; row < to.rows; row++) {
      for (var column = 0; column < to.columns; column++) {
        if (to.buttonAt(row, column) != null) continue;
        return _withoutButton(
          fromId,
          buttonId,
        ).putButton(toId, (row: row, column: column), button);
      }
    }
    return null;
  }

  /// Deletes a button. If it was the only way into a folder, the folder goes
  /// too.
  Vocabulary deleteButton(String pageId, String buttonId) {
    final changed = _withoutButton(pageId, buttonId);
    final left = {
      for (final id in changed.pagesWithin(homePageId)) id: changed.pages[id]!,
    };
    final buttons = {for (final page in left.values) ...page.buttons.keys};
    return changed.copyWith(
      frozenRow: frozenRow.where(buttons.contains).toList(),
      pages: left,
    );
  }

  Vocabulary _withoutButton(String pageId, String buttonId) {
    final page = pages[pageId]!;
    return withPage(
      page.copyWith(
        slots: [
          for (final row in page.slots)
            [for (final id in row) id == buttonId ? null : id],
        ],
        buttons: {...page.buttons}..remove(buttonId),
      ),
    );
  }

  /// Adds or removes a button from the words shown in every folder.
  Vocabulary setCoreWord(String buttonId, bool isCore) => copyWith(
    frozenRow: [
      for (final id in frozenRow)
        if (id != buttonId) id,
      if (isCore) buttonId,
    ],
  );

  /// [pageId] and every page that can be opened from it, nearest first.
  List<String> pagesWithin(String pageId) {
    final found = <String>{pageId};
    final queue = [pageId];
    for (var i = 0; i < queue.length; i++) {
      for (final button in pages[queue[i]]?.buttons.values ?? <AACButton>[]) {
        final target = button.targetPageId;
        if (button.action != ButtonAction.openFolder) continue;
        if (pages.containsKey(target) && found.add(target!)) queue.add(target);
      }
    }
    return queue;
  }
}

extension on BoardPage {
  /// A copy of the slots that can be changed, big enough to include [slot].
  List<List<String?>> slotsCovering(Slot slot) => [
    for (var row = 0; row < max(slots.length, slot.row + 1); row++)
      [
        if (row < slots.length) ...slots[row],
        for (
          var column = row < slots.length ? slots[row].length : 0;
          column <= slot.column;
          column++
        )
          null,
      ],
  ];
}

/// An id that no other button or page has.
String newId(String kind) {
  final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final chance = Random().nextInt(1 << 20).toRadixString(36);
  return '$kind-$time-$chance';
}
