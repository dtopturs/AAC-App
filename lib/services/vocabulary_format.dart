import '../models/aac_models.dart';

/// Reads a saved vocabulary of any version this app has ever written.
/// Throws if it is damaged or comes from a newer version.
Vocabulary readVocabulary(Map<String, dynamic> json) {
  return switch (json['version']) {
    1 => _fromVersion1(json['data'] as Map<String, dynamic>),
    Vocabulary.version => Vocabulary.fromJson(json),
    final other => throw FormatException('Unknown vocabulary version: $other'),
  };
}

/// Version 1 had one default grid size, English text only, a shared image
/// table, and button ids that repeated between boards.
Vocabulary _fromVersion1(Map<String, dynamic> data) {
  final images = data['images'] as Map<String, dynamic>? ?? {};

  AACButton button(String boardId, Map<String, dynamic> old) {
    final label = old['label'] as String;
    final speech = old['vocalization'] as String?;
    final image = images[old['imageId']] as Map<String, dynamic>?;
    return AACButton(
      id: '$boardId/${old['id']}',
      label: LocalizedText(label),
      speech: speech == null || speech == label ? null : LocalizedText(speech),
      picture: image == null
          ? null
          : PictureRef(PictureSource.asset, image['path'] as String),
      color: old['backgroundColor'] as int?,
      action: switch ((old['action'], old['specialAction'])) {
        ('navigate', _) => ButtonAction.openFolder,
        ('special', 'home') => ButtonAction.home,
        ('special', 'back') => ButtonAction.back,
        _ => ButtonAction.speak,
      },
      targetPageId: old['loadBoardId'] as String?,
    );
  }

  BoardPage page(Map<String, dynamic> board) {
    final id = board['id'] as String;
    final buttons = [
      for (final old in (board['buttons'] as Map<String, dynamic>).values)
        button(id, old as Map<String, dynamic>),
    ];
    return BoardPage(
      id: id,
      name: LocalizedText(board['name'] as String),
      rows: (board['rows'] ?? data['gridRows']) as int,
      columns: (board['columns'] ?? data['gridColumns']) as int,
      slots: [
        for (final row in board['order'] as List<dynamic>)
          [
            for (final oldId in row as List<dynamic>)
              oldId == null ? null : '$id/$oldId',
          ],
      ],
      buttons: {for (final button in buttons) button.id: button},
    );
  }

  final pages = [
    for (final board in (data['boards'] as Map<String, dynamic>).values)
      page(board as Map<String, dynamic>),
  ];
  final homePageId = data['rootBoardId'] as String;
  if (!pages.any((page) => page.id == homePageId)) {
    throw const FormatException('The saved boards have no home board');
  }
  return Vocabulary(
    homePageId: homePageId,
    pages: {for (final page in pages) page.id: page},
  );
}

/// Brings boards saved by an earlier version of the app up to date with
/// [starter], without touching anything the user could have changed.
///
/// [hasPicture] tells whether the ARASAAC picture with an id can be shown.
Vocabulary updateSavedBoards(
  Vocabulary saved,
  Vocabulary starter, {
  bool Function(String id)? hasPicture,
}) {
  final updated = restoreMissingPages(
    addKorean(
      replaceOldPictures(saved, starter, hasPicture: hasPicture),
      starter,
    ),
    starter,
  );
  // The last core word can't be removed, so none means the boards were saved
  // before this feature existed.
  return updated.frozenRow.isEmpty
      ? updated.copyWith(frozenRow: _findCoreWords(updated, starter))
      : updated;
}

/// The buttons in [saved] that match the core words of [starter], by id or, for
/// boards from before ids were shared, by word.
List<String> _findCoreWords(Vocabulary saved, Vocabulary starter) {
  final ids = <String, String>{
    for (final button in saved.homePage.buttons.values)
      if (button.action == ButtonAction.speak)
        button.label.en.toLowerCase(): button.id,
  };
  return [
    for (final id in starter.frozenRow)
      if (saved.homePage.buttons.containsKey(id))
        id
      else
        ?ids[starter.homePage.buttons[id]?.label.en.toLowerCase()],
  ];
}

/// Gives buttons whose picture is no longer included in the app the picture
/// [starter] has for the same button, or for the same word.
Vocabulary replaceOldPictures(
  Vocabulary saved,
  Vocabulary starter, {
  bool Function(String id)? hasPicture,
}) {
  final starterButtons = {
    for (final page in starter.pages.values) ...page.buttons,
  };
  final included = {
    for (final button in starterButtons.values)
      if (button.picture != null) button.picture!.id,
  };
  bool isOld(AACButton button) => switch (button.picture?.source) {
    PictureSource.asset => true,
    PictureSource.arasaac => !(hasPicture ?? included.contains)(
      button.picture!.id,
    ),
    PictureSource.photo || null => false,
  };
  if (!saved.pages.values.any((page) => page.buttons.values.any(isOld))) {
    return saved;
  }

  final pictures = <String, PictureRef>{};
  for (final page in starter.pages.values) {
    for (final button in page.buttons.values) {
      final picture = button.picture;
      if (picture == null) continue;
      pictures.putIfAbsent(button.label.en.toLowerCase(), () => picture);
    }
  }
  return saved.copyWith(
    pages: {
      for (final page in saved.pages.values)
        page.id: page.copyWith(
          buttons: {
            for (final button in page.buttons.values)
              button.id: isOld(button)
                  ? button.withPicture(
                      starterButtons.containsKey(button.id)
                          ? starterButtons[button.id]!.picture
                          : pictures[button.label.en.toLowerCase()],
                    )
                  : button,
          },
        ),
    },
  );
}

/// Gives the buttons and pages in [saved] the Korean words of [starter]. Words
/// that already have Korean, or that [starter] doesn't have, stay as they are.
Vocabulary addKorean(Vocabulary saved, Vocabulary starter) {
  final translate = koreanFrom(starter);
  return saved.copyWith(
    pages: {
      for (final page in saved.pages.values)
        page.id: page.copyWith(
          name: _withKorean(page.name, starter.pages[page.id]?.name),
          buttons: {
            for (final button in page.buttons.values)
              button.id: translate(button),
          },
        ),
    },
  );
}

/// Adds Korean to a button from the same one in [starter], or else from one with
/// the same word. The same one is best, as "orange" is a fruit and a color.
AACButton Function(AACButton button) koreanFrom(Vocabulary starter) {
  String key(AACButton button) =>
      '${button.action.name} ${button.label.en.toLowerCase()}';
  final byId = <String, AACButton>{};
  final byWord = <String, AACButton>{};
  for (final page in [starter.homePage, ...starter.pages.values]) {
    for (final button in page.buttons.values) {
      byId[button.id] = button;
      byWord.putIfAbsent(key(button), () => button);
    }
  }
  return (button) {
    if (button.label.ko != null || button.speech?.ko != null) return button;
    final same = byId[button.id];
    final match = same != null && key(same) == key(button)
        ? same
        : byWord[key(button)];
    if (match == null) return button;
    return button.withKorean(match.label.ko, speech: match.speech?.ko);
  };
}

LocalizedText _withKorean(LocalizedText text, LocalizedText? starter) =>
    text.ko == null && text.en == starter?.en ? starter! : text;

/// Puts back pages that folders in [saved] open but that are missing, such as
/// ones that were damaged, when [starter] has them.
Vocabulary restoreMissingPages(Vocabulary saved, Vocabulary starter) {
  final pages = {...saved.pages};
  final unchecked = [...pages.values];
  while (unchecked.isNotEmpty) {
    for (final button in unchecked.removeLast().buttons.values) {
      final page = starter.pages[button.targetPageId];
      if (page == null || pages.containsKey(page.id)) continue;
      pages[page.id] = page;
      unchecked.add(page);
    }
  }
  return pages.length == saved.pages.length
      ? saved
      : saved.copyWith(pages: pages);
}
