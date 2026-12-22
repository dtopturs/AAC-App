/// The app's board data. Plain immutable data, with no Flutter imports, so
/// command-line tools can use it too.
library;

/// The languages the app can talk in.
enum AppLanguage {
  english('en', 'en-US', 'English'),
  korean('ko', 'ko-KR', '한국어');

  final String code;

  /// What the device calls its voice for this language.
  final String locale;

  /// Its name in the language itself.
  final String title;

  const AppLanguage(this.code, this.locale, this.title);
}

/// Words in English, with Korean where it has been added.
class LocalizedText {
  final String en;
  final String? ko;

  const LocalizedText(this.en, {this.ko});

  factory LocalizedText.fromJson(Map<String, dynamic> json) =>
      LocalizedText(json['en'] as String, ko: json['ko'] as String?);

  Map<String, dynamic> toJson() => {'en': en, if (ko != null) 'ko': ko};

  /// The text for [languageCode], or English if there is none.
  String of(String languageCode) => languageCode == 'ko' ? ko ?? en : en;
}

enum WordType {
  pronoun,
  verb,
  adjective,
  adverb,
  noun,
  preposition,
  question,
  social,
  other,
}

enum ButtonAction { speak, openFolder, home, back }

enum PictureSource {
  /// Shipped with the app. The id is the asset's path.
  asset,

  /// An ARASAAC pictogram. The id is its ARASAAC number.
  arasaac,

  /// The user's own photo. The id is its file name.
  photo,
}

/// Points at a picture without boards needing to know where it is stored.
class PictureRef {
  final PictureSource source;
  final String id;

  const PictureRef(this.source, this.id);

  @override
  bool operator ==(Object other) =>
      other is PictureRef && other.source == source && other.id == id;

  @override
  int get hashCode => Object.hash(source, id);

  factory PictureRef.fromJson(Map<String, dynamic> json) => PictureRef(
    PictureSource.values.byName(json['source'] as String),
    json['id'] as String,
  );

  Map<String, dynamic> toJson() => {'source': source.name, 'id': id};
}

class AACButton {
  /// Unique across the whole vocabulary, not just its page.
  final String id;
  final LocalizedText label;

  /// What is said aloud, when it differs from [label].
  final LocalizedText? speech;
  final PictureRef? picture;
  final WordType wordType;

  /// ARGB. Null means "use the color for [wordType]".
  final int? color;
  final ButtonAction action;

  /// The page a folder opens.
  final String? targetPageId;

  /// A recording to play instead of speaking.
  final String? audioFile;

  /// Hidden buttons leave a gap, so the buttons around them never shift.
  final bool hidden;

  const AACButton({
    required this.id,
    required this.label,
    this.speech,
    this.picture,
    this.wordType = WordType.other,
    this.color,
    this.action = ButtonAction.speak,
    this.targetPageId,
    this.audioFile,
    this.hidden = false,
  });

  /// What is said aloud. A Korean word is said as it is written, even if the
  /// English one is said differently.
  LocalizedText get spoken => speech == null
      ? label
      : LocalizedText(speech!.en, ko: speech!.ko ?? label.ko);

  /// A copy that shows [label] in Korean, and says [speech] if that differs.
  AACButton withKorean(String? label, {String? speech}) => copyWith(
    label: LocalizedText(this.label.en, ko: label),
    speech: speech == null ? this.speech : LocalizedText(spoken.en, ko: speech),
  );

  /// A copy with [picture], which unlike in [copyWith] may be null for none.
  AACButton withPicture(PictureRef? picture) => AACButton(
    id: id,
    label: label,
    speech: speech,
    picture: picture,
    wordType: wordType,
    color: color,
    action: action,
    targetPageId: targetPageId,
    audioFile: audioFile,
    hidden: hidden,
  );

  factory AACButton.fromJson(Map<String, dynamic> json) {
    final speech = json['speech'] as Map<String, dynamic>?;
    final picture = json['picture'] as Map<String, dynamic>?;
    return AACButton(
      id: json['id'] as String,
      label: LocalizedText.fromJson(json['label'] as Map<String, dynamic>),
      speech: speech == null ? null : LocalizedText.fromJson(speech),
      picture: picture == null ? null : PictureRef.fromJson(picture),
      wordType: WordType.values.byName(json['wordType'] as String? ?? 'other'),
      color: json['color'] as int?,
      action: ButtonAction.values.byName(json['action'] as String? ?? 'speak'),
      targetPageId: json['targetPageId'] as String?,
      audioFile: json['audioFile'] as String?,
      hidden: json['hidden'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label.toJson(),
    if (speech != null) 'speech': speech!.toJson(),
    if (picture != null) 'picture': picture!.toJson(),
    if (wordType != WordType.other) 'wordType': wordType.name,
    if (color != null) 'color': color,
    if (action != ButtonAction.speak) 'action': action.name,
    if (targetPageId != null) 'targetPageId': targetPageId,
    if (audioFile != null) 'audioFile': audioFile,
    if (hidden) 'hidden': true,
  };

  AACButton copyWith({
    LocalizedText? label,
    LocalizedText? speech,
    PictureRef? picture,
    WordType? wordType,
    int? color,
    ButtonAction? action,
    String? targetPageId,
    String? audioFile,
    bool? hidden,
  }) {
    return AACButton(
      id: id,
      label: label ?? this.label,
      speech: speech ?? this.speech,
      picture: picture ?? this.picture,
      wordType: wordType ?? this.wordType,
      color: color ?? this.color,
      action: action ?? this.action,
      targetPageId: targetPageId ?? this.targetPageId,
      audioFile: audioFile ?? this.audioFile,
      hidden: hidden ?? this.hidden,
    );
  }
}

/// One screen of buttons: the home page, or the inside of a folder.
class BoardPage {
  final String id;
  final LocalizedText name;
  final int rows;
  final int columns;

  /// `slots[row][column]` is a button id, or null for a gap. May be larger than
  /// the grid: buttons outside it come back if the grid grows again.
  final List<List<String?>> slots;
  final Map<String, AACButton> buttons;

  const BoardPage({
    required this.id,
    required this.name,
    required this.rows,
    required this.columns,
    required this.slots,
    required this.buttons,
  });

  factory BoardPage.fromJson(Map<String, dynamic> json) {
    return BoardPage(
      id: json['id'] as String,
      name: LocalizedText.fromJson(json['name'] as Map<String, dynamic>),
      rows: json['rows'] as int,
      columns: json['columns'] as int,
      slots: [
        for (final row in json['slots'] as List<dynamic>)
          (row as List<dynamic>).cast<String?>().toList(),
      ],
      buttons: {
        for (final button in json['buttons'] as List<dynamic>)
          (button as Map<String, dynamic>)['id'] as String: AACButton.fromJson(
            button,
          ),
      },
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name.toJson(),
    'rows': rows,
    'columns': columns,
    'slots': slots,
    'buttons': [for (final button in buttons.values) button.toJson()],
  };

  BoardPage copyWith({
    LocalizedText? name,
    int? rows,
    int? columns,
    List<List<String?>>? slots,
    Map<String, AACButton>? buttons,
  }) {
    return BoardPage(
      id: id,
      name: name ?? this.name,
      rows: rows ?? this.rows,
      columns: columns ?? this.columns,
      slots: slots ?? this.slots,
      buttons: buttons ?? this.buttons,
    );
  }

  AACButton? buttonAt(int row, int column) {
    if (row < 0 || row >= slots.length) return null;
    if (column < 0 || column >= slots[row].length) return null;
    return buttons[slots[row][column]];
  }

  /// How many buttons would not fit on a [rows] x [columns] grid.
  int buttonsOutside(int rows, int columns) {
    var count = 0;
    for (var row = 0; row < slots.length; row++) {
      for (var column = 0; column < slots[row].length; column++) {
        final isOutside = row >= rows || column >= columns;
        if (isOutside && buttonAt(row, column) != null) count++;
      }
    }
    return count;
  }
}

/// Everything a person can say with the app: all pages and folders.
class Vocabulary {
  static const version = 2;

  final String homePageId;

  /// Ids of the buttons that stay visible in every folder.
  final List<String> frozenRow;
  final Map<String, BoardPage> pages;

  const Vocabulary({
    required this.homePageId,
    this.frozenRow = const [],
    required this.pages,
  });

  BoardPage get homePage => pages[homePageId]!;

  /// Throws a [FormatException] if the home page is missing.
  factory Vocabulary.fromJson(Map<String, dynamic> json) {
    final homePageId = json['homePageId'] as String;
    final pages = {
      for (final page in json['pages'] as List<dynamic>)
        (page as Map<String, dynamic>)['id'] as String: BoardPage.fromJson(
          page,
        ),
    };
    if (!pages.containsKey(homePageId)) {
      throw const FormatException('The vocabulary has no home page');
    }
    return Vocabulary(
      homePageId: homePageId,
      frozenRow: (json['frozenRow'] as List<dynamic>? ?? []).cast<String>(),
      pages: pages,
    );
  }

  Map<String, dynamic> toJson() => {
    'version': version,
    'homePageId': homePageId,
    'frozenRow': frozenRow,
    'pages': [for (final page in pages.values) page.toJson()],
  };

  Vocabulary copyWith({
    String? homePageId,
    List<String>? frozenRow,
    Map<String, BoardPage>? pages,
  }) {
    return Vocabulary(
      homePageId: homePageId ?? this.homePageId,
      frozenRow: frozenRow ?? this.frozenRow,
      pages: pages ?? this.pages,
    );
  }

  /// A copy with [page] added, or replaced if its id exists.
  Vocabulary withPage(BoardPage page) =>
      copyWith(pages: {...pages, page.id: page});
}
