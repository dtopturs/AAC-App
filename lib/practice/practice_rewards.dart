import '../models/aac_models.dart';
import 'activities.dart';

/// What a finished round brings.
enum RewardKind { postcards, dressUp }

/// Where on the turtle something goes. Only one thing fits in each spot.
enum TurtleSpot { hat, glasses, neck, shell }

/// Things the turtle can wear.
enum TurtleItem {
  sunHat('Sun hat', TurtleSpot.hat),
  beanie('Beanie', TurtleSpot.hat),
  cap('Cap', TurtleSpot.hat),
  partyHat('Party hat', TurtleSpot.hat),
  sunglasses('Sunglasses', TurtleSpot.glasses),
  roundGlasses('Round glasses', TurtleSpot.glasses),
  redScarf('Red scarf', TurtleSpot.neck),
  bowTie('Bow tie', TurtleSpot.neck),
  flowerShell('Flowers', TurtleSpot.shell),
  starShell('Stars', TurtleSpot.shell),
  stripedShell('Stripes', TurtleSpot.shell),
  heartShell('Hearts', TurtleSpot.shell);

  final String title;
  final TurtleSpot spot;

  const TurtleItem(this.title, this.spot);
}

/// Something that was said during a round, with its picture if it has one.
class PostcardWord {
  final String text;
  final PictureRef? picture;

  const PostcardWord(this.text, this.picture);

  factory PostcardWord.fromJson(Map<String, dynamic> json) {
    final picture = json['picture'] as Map<String, dynamic>?;
    return PostcardWord(
      json['text'] as String,
      picture == null ? null : PictureRef.fromJson(picture),
    );
  }

  Map<String, dynamic> toJson() => {
    'text': text,
    if (picture != null) 'picture': picture!.toJson(),
  };
}

/// A memory of one round.
class Postcard {
  final DateTime time;
  final String title;

  /// Null unless the round was a trip.
  final Place? place;
  final List<PostcardWord> words;

  const Postcard({
    required this.time,
    required this.title,
    this.place,
    required this.words,
  });

  factory Postcard.fromJson(Map<String, dynamic> json) => Postcard(
    time: DateTime.fromMillisecondsSinceEpoch(json['time'] as int),
    title: json['title'] as String,
    place: Place.values.asNameMap()[json['place']],
    words: [
      for (final word in json['words'] as List<dynamic>)
        PostcardWord.fromJson(word as Map<String, dynamic>),
    ],
  );

  Map<String, dynamic> toJson() => {
    'time': time.millisecondsSinceEpoch,
    'title': title,
    if (place != null) 'place': place!.name,
    'words': [for (final word in words) word.toJson()],
  };

  /// What is read aloud.
  String get spoken => words.isEmpty
      ? title
      : '$title. ${words.map((word) => word.text).join(', ')}';
}
