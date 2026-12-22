import '../models/aac_models.dart';
import 'practice_prompts.dart';

/// The ways to practice. Each works differently on screen.
enum ActivityKind {
  thisOrThat(
    LocalizedText('This or that', ko: '둘 중 하나'),
    LocalizedText('Pick what you like', ko: '마음에 드는 걸 골라요'),
  ),
  dayOut(
    LocalizedText('Day out', ko: '나들이'),
    LocalizedText('Go somewhere together', ko: '같이 나가요'),
  ),
  wordHunt(
    LocalizedText('Word hunt', ko: '단어 찾기'),
    LocalizedText('Find words on the board', ko: '판에서 단어를 찾아요'),
  ),
  makeIt(
    LocalizedText('Make it', ko: '문장 만들기'),
    LocalizedText('Finish a sentence', ko: '문장을 완성해요'),
  ),
  question(
    LocalizedText('Your questions', ko: '직접 만든 질문'),
    LocalizedText('From your helper', ko: '준비해 둔 질문이에요'),
  );

  final LocalizedText title;
  final LocalizedText detail;

  const ActivityKind(this.title, this.detail);
}

/// Where a day out goes.
enum Place {
  cafe(LocalizedText('At the cafe', ko: '카페에서')),
  movie(LocalizedText('At the movies', ko: '영화관에서')),
  shop(LocalizedText('Going shopping', ko: '쇼핑하기')),
  bus(LocalizedText('On the bus', ko: '버스에서')),
  doctor(LocalizedText('At the doctor', ko: '병원에서')),
  party(LocalizedText('At the party', ko: '파티에서'));

  final LocalizedText title;

  const Place(this.title);
}

/// One thing the turtle says, and what it does with the answer.
///
/// In every reply, {} is replaced by the word that was said.
class PracticeStep {
  /// Stays the same, to avoid repeating what came up recently.
  final String id;
  final ActivityKind kind;

  /// Short, as it is read aloud.
  final String say;

  /// Words that fit well, most likely ones first. They are shown as pictures.
  final List<String> ideas;

  /// More words that fit, but aren't shown.
  final List<String> words;

  /// Any word in these folders, or in folders inside them, is a good answer
  /// too. That includes words added later.
  final Set<String> folders;

  /// The words a sentence begins with.
  final String start;
  final Place? place;

  final String fits;
  final String related;

  /// For words that have nothing to do with it. The story goes on anyway.
  final String other;

  /// For "no" and "don't want".
  final String no;

  const PracticeStep({
    required this.id,
    required this.kind,
    required this.say,
    required this.ideas,
    this.words = const [],
    this.folders = const {},
    this.start = '',
    this.place,
    required this.fits,
    String? related,
    required this.other,
    this.no = 'Okay. Not this time.',
  }) : related = related ?? fits;

  /// What the turtle chooses when it helps.
  String get usual => ideas.first;

  /// A helper's own question. Any answer is fine.
  /// [usualReply] is said if the helper wrote none.
  factory PracticeStep.own(
    PracticePrompt prompt, {
    String usualReply = PracticePrompt.usualReply,
  }) {
    final reply = prompt.hasUsualReply ? usualReply : prompt.reply;
    return PracticeStep(
      id: 'own/${prompt.text}',
      kind: ActivityKind.question,
      say: prompt.text,
      ideas: [for (final answer in prompt.answers) answer.join(' ')],
      fits: reply,
      other: reply,
      no: reply,
    );
  }
}

/// Pairs to choose from. Neither is ever the right one.
const _pairs = [
  ('coffee', 'tea'),
  ('pizza', 'sushi'),
  ('hamburger', 'tacos'),
  ('ice cream', 'cake'),
  ('apple', 'banana'),
  ('chips', 'cookie'),
  ('juice', 'soda'),
  ('noodles', 'rice'),
  ('kimchi', 'salad'),
  ('chocolate', 'strawberry'),
  ('beach', 'mountain'),
  ('park', 'mall'),
  ('movie', 'music'),
  ('museum', 'zoo'),
  ('restaurant', 'home'),
  ('dog', 'cat'),
  ('bird', 'rabbit'),
  ('bus', 'train'),
  ('car', 'bicycle'),
  ('soccer', 'basketball'),
  ('dance', 'sing'),
  ('sun', 'snow'),
  ('morning', 'night'),
  ('red', 'blue'),
  ('guitar', 'piano'),
  ('bowling', 'karaoke'),
  ('puzzle', 'cards'),
  ('hot', 'cold'),
];

String _capital(String text) => text[0].toUpperCase() + text.substring(1);

final List<PracticeStep> thisOrThatSteps = [
  for (final (index, (one, two)) in _pairs.indexed)
    PracticeStep(
      id: 'pair/$one',
      kind: ActivityKind.thisOrThat,
      say: '${_capital(one)} or $two?',
      ideas: [one, two],
      // The turtle has its own taste, which is as good as anyone's.
      fits: index.isEven ? '{}! Me too!' : '{}! Nice choice!',
      other: '{}! You like that better.',
      no: "Neither! That's okay.",
    ),
];

const _food = {'food', 'drinks'};
const _thanks = '{}! Thanks for telling me.';

/// Every place has three moments, in this order.
const Map<Place, List<PracticeStep>> dayOutSteps = {
  Place.cafe: [
    PracticeStep(
      id: 'cafe/1',
      kind: ActivityKind.dayOut,
      place: Place.cafe,
      say: "We're at the cafe! What would you like?",
      ideas: ['tea', 'coffee', 'juice', 'hot chocolate', 'smoothie', 'water'],
      folders: _food,
      fits: '{}! Coming up.',
      related: '{}! Good idea.',
      other: "You said {}! I'll get us tea.",
      no: 'Okay. Nothing for now.',
    ),
    PracticeStep(
      id: 'cafe/2',
      kind: ActivityKind.dayOut,
      place: Place.cafe,
      say: 'Something to eat?',
      ideas: ['cake', 'sandwich', 'cookie', 'muffin', 'donut', 'bagel'],
      folders: _food,
      fits: '{}! That looks good.',
      other: "You said {}! Let's share some cake.",
      no: 'Okay. No food today.',
    ),
    PracticeStep(
      id: 'cafe/3',
      kind: ActivityKind.dayOut,
      place: Place.cafe,
      say: 'Time to go. What do we say?',
      ideas: ['Thank you', 'Goodbye', 'Have a nice day', 'See you later'],
      folders: {'chat'},
      fits: "{}! That's kind.",
      other: 'You said {}! And thank you!',
      no: "Okay. Let's go.",
    ),
  ],
  Place.movie: [
    PracticeStep(
      id: 'movie/1',
      kind: ActivityKind.dayOut,
      place: Place.movie,
      say: 'Movie time! What should we watch?',
      ideas: ['cartoon', 'funny', 'music', 'sports', 'dog', 'news'],
      words: ['scary', 'love', 'sad'],
      folders: {'activities', 'animals', 'sports', 'describe', 'holidays'},
      fits: "{}! Let's watch that.",
      other: "You said {}! Let's try a cartoon.",
      no: "Okay. We'll just sit.",
    ),
    PracticeStep(
      id: 'movie/2',
      kind: ActivityKind.dayOut,
      place: Place.movie,
      say: 'Want a snack?',
      ideas: ['popcorn', 'candy', 'soda', 'chips', 'ice cream', 'water'],
      words: ['yes'],
      folders: _food,
      fits: '{}! Here you go.',
      other: 'You said {}! I got popcorn.',
      no: 'Okay. No snack.',
    ),
    PracticeStep(
      id: 'movie/3',
      kind: ActivityKind.dayOut,
      place: Place.movie,
      say: 'How was the movie?',
      ideas: ['happy', 'bored', 'excited', 'sad', 'scared', 'surprised'],
      words: ['like', 'good', 'bad'],
      folders: {'feelings', 'describe'},
      fits: _thanks,
      other: 'You said {}! Thanks for telling me.',
      no: "Not for you? That's okay.",
    ),
  ],
  Place.shop: [
    PracticeStep(
      id: 'shop/1',
      kind: ActivityKind.dayOut,
      place: Place.shop,
      say: "Let's go shopping! What do we need?",
      ideas: ['shoes', 'hat', 'jacket', 'book', 'headphones', 'gift'],
      folders: {
        'clothes', 'food', 'drinks', 'house', 'shopping', 'activities', //
        'learning', 'holidays', 'sports',
      },
      fits: '{}! In the basket.',
      other: "You said {}! Let's look at shoes.",
      no: "Okay. We'll just look.",
    ),
    PracticeStep(
      id: 'shop/2',
      kind: ActivityKind.dayOut,
      place: Place.shop,
      say: 'Which color?',
      ideas: ['blue', 'red', 'green', 'black', 'yellow', 'purple'],
      folders: {'colors'},
      fits: '{}! Looks great.',
      other: "You said {}! I'll take blue.",
      no: 'Okay. Any color is fine.',
    ),
    PracticeStep(
      id: 'shop/3',
      kind: ActivityKind.dayOut,
      place: Place.shop,
      say: 'Time to pay! How?',
      ideas: ['cash', 'credit card', 'cell phone'],
      folders: {'shopping', 'numbers'},
      fits: '{}! All paid.',
      other: 'You said {}! I have some cash.',
      no: "Okay. We won't buy it.",
    ),
  ],
  Place.bus: [
    PracticeStep(
      id: 'bus/1',
      kind: ActivityKind.dayOut,
      place: Place.bus,
      say: 'The bus is here! Where to?',
      ideas: ['park', 'library', 'beach', 'mall', 'zoo', 'home'],
      folders: {'places', 'house', 'nature'},
      fits: "{}! Let's go.",
      other: "You said {}! Let's try the park.",
      no: "Okay. We'll just ride.",
    ),
    PracticeStep(
      id: 'bus/2',
      kind: ActivityKind.dayOut,
      place: Place.bus,
      say: 'Look outside! What could we see?',
      ideas: ['tree', 'dog', 'car', 'cloud', 'river', 'bird'],
      folders: {'nature', 'animals', 'travel', 'places', 'people', 'house'},
      fits: '{}! Good one.',
      other: 'You said {}! I see a tree.',
      no: 'Okay. Just relax.',
    ),
    PracticeStep(
      id: 'bus/3',
      kind: ActivityKind.dayOut,
      place: Place.bus,
      say: "We're here! How do you feel?",
      ideas: ['happy', 'tired', 'excited', 'hungry', 'calm', 'bored'],
      folders: {'feelings', 'describe', 'health'},
      fits: _thanks,
      other: 'You said {}! Thanks for telling me.',
      no: 'Okay. Thanks for telling me.',
    ),
  ],
  Place.doctor: [
    PracticeStep(
      id: 'doctor/1',
      kind: ActivityKind.dayOut,
      place: Place.doctor,
      say: "We're at the doctor. How do you feel?",
      ideas: ['okay', 'sick', 'nervous', 'tired', 'hurt', 'worried'],
      folders: {'feelings', 'health', 'body', 'describe'},
      fits: '{}. Thanks for telling me.',
      other: 'You said {}. Thanks for telling me.',
      no: 'Okay. Thanks for telling me.',
    ),
    PracticeStep(
      id: 'doctor/2',
      kind: ActivityKind.dayOut,
      place: Place.doctor,
      say: 'What should the doctor look at?',
      ideas: ['ear', 'arm', 'mouth', 'eye', 'stomach', 'foot'],
      folders: {'body', 'health'},
      fits: '{}. The doctor takes a look.',
      other: 'You said {}. The doctor looks at my ear.',
      no: 'Okay. Not today.',
    ),
    PracticeStep(
      id: 'doctor/3',
      kind: ActivityKind.dayOut,
      place: Place.doctor,
      say: 'What helps you feel better?',
      ideas: ['music', 'rest', 'water', 'hug', 'walk', 'friend'],
      folders: {
        'activities', 'food', 'drinks', 'people', 'house', 'health', //
        'actions', 'animals',
      },
      fits: '{}! Good to know.',
      other: 'You said {}! For me, music helps.',
      no: 'Okay. Some quiet, then.',
    ),
  ],
  Place.party: [
    PracticeStep(
      id: 'party/1',
      kind: ActivityKind.dayOut,
      place: Place.party,
      say: 'A birthday party! What do we bring?',
      ideas: ['gift', 'cake', 'flower', 'card', 'soda', 'music'],
      folders: {'holidays', 'food', 'drinks', 'activities', 'nature'},
      fits: '{}! Perfect.',
      other: "You said {}! Let's bring a gift.",
      no: "Okay. We'll just come.",
    ),
    PracticeStep(
      id: 'party/2',
      kind: ActivityKind.dayOut,
      place: Place.party,
      say: 'Your friend is here! What do we say?',
      ideas: ['Happy birthday', 'Hello', 'How are you?', 'Nice to meet you'],
      folders: {'chat', 'holidays'},
      fits: '{}! What a nice hello.',
      other: 'You said {}! And happy birthday!',
      no: 'Okay. A wave is fine too.',
    ),
    PracticeStep(
      id: 'party/3',
      kind: ActivityKind.dayOut,
      place: Place.party,
      say: 'What should we do now?',
      ideas: ['dance', 'sing', 'game', 'eat', 'talk', 'cards'],
      folders: {'activities', 'sports', 'actions', 'food', 'drinks'},
      fits: "{}! Let's do it.",
      other: "You said {}! Let's dance.",
      no: "Okay. We'll sit for a bit.",
    ),
  ],
};

PracticeStep _hunt(
  String say, {
  required List<String> ideas,
  Set<String> folders = const {},
}) => PracticeStep(
  id: 'hunt/${ideas.first}',
  kind: ActivityKind.wordHunt,
  say: say,
  ideas: ideas,
  folders: folders,
  fits: '{}! You found one!',
  other: "That's {}!",
);

final List<PracticeStep> wordHuntSteps = [
  _hunt('Find something to drink.', ideas: ['water'], folders: {'drinks'}),
  _hunt('Find something to eat.', ideas: ['pizza'], folders: {'food'}),
  _hunt('Find an animal.', ideas: ['dog'], folders: {'animals'}),
  _hunt('Find a color.', ideas: ['blue'], folders: {'colors'}),
  _hunt('Find something to wear.', ideas: ['hat'], folders: {'clothes'}),
  _hunt('Find a place to go.', ideas: ['park'], folders: {'places'}),
  _hunt('Find a sport.', ideas: ['soccer'], folders: {'sports'}),
  _hunt('Find a feeling.', ideas: ['happy'], folders: {'feelings'}),
  _hunt('Find something fun.', ideas: ['game'], folders: {'activities'}),
  _hunt('Find something from nature.', ideas: ['tree'], folders: {'nature'}),
  _hunt(
    'Find something in the sky.',
    ideas: ['sun', 'moon', 'star', 'cloud', 'rainbow', 'bird', 'airplane'],
  ),
  _hunt(
    'Find something with wheels.',
    ideas: ['bus', 'car', 'train', 'bicycle', 'truck', 'taxi', 'motorcycle'],
    folders: {'travel'},
  ),
  _hunt(
    'Find something sweet.',
    ideas: ['cookie', 'honey', 'sugar', 'dessert', 'sweet'],
    folders: {'snacks', 'fruit'},
  ),
  _hunt('Find some music.', ideas: ['music', 'song'], folders: {'music_tv'}),
  for (final word in const [
    'help', 'more', 'want', 'go', 'like', 'yes', 'different', 'look', //
  ])
    PracticeStep(
      id: 'hunt/$word',
      kind: ActivityKind.wordHunt,
      say: 'Find "$word".',
      ideas: [word],
      fits: '{}! You found it!',
      other: "That's {}!",
    ),
];

PracticeStep _sentence(String start, String say, List<String> ideas) =>
    PracticeStep(
      id: 'make/$start',
      kind: ActivityKind.makeIt,
      start: start,
      say: say,
      ideas: ideas,
      fits: '{}! Great sentence.',
      other: '{}! I like how you put that.',
      no: 'Okay. Not this one.',
    );

final List<PracticeStep> makeItSteps = [
  _sentence('I want', 'What do you want?', ['pizza', 'music', 'coffee', 'hug']),
  _sentence('I like', 'What do you like?', ['music', 'dog', 'cake', 'soccer']),
  _sentence('I feel', 'How do you feel?', ['happy', 'tired', 'hungry']),
  _sentence('I need', 'What do you need?', ['water', 'help', 'rest', 'friend']),
  _sentence('I see', 'What do you see?', ['chair', 'window', 'friend']),
  _sentence('I love', 'What do you love?', ['family', 'music', 'pizza', 'cat']),
  _sentence('I want to', 'What do you want to do?', ['play', 'dance', 'sleep']),
  _sentence('Can I have', 'What would you like to have?', [
    'juice',
    'cookie',
    'book',
  ]),
  _sentence("I don't like", "What don't you like?", ['spider', 'rain', 'cold']),
  _sentence("Let's go to", 'Where should we go?', ['park', 'beach', 'cafe']),
  _sentence("Let's play", 'What should we play?', ['cards', 'soccer', 'music']),
  _sentence('Look at the', 'What should I look at?', ['moon', 'dog', 'flower']),
];
