/// What kind of practice a prompt gives, from easiest to hardest.
enum PracticeKind {
  find('Find words', 'Find a word on the board'),
  phrase('Build phrases', 'Put words together'),
  situation('Everyday situations', 'Decide what to say'),
  open('Your turn', 'Say anything you like');

  final String title;
  final String detail;

  const PracticeKind(this.title, this.detail);
}

/// Something to respond to with the board.
class PracticePrompt {
  final PracticeKind kind;

  /// Shown and read aloud.
  final String text;

  /// Words that count as an answer, each in order. Other words may be mixed in.
  /// Empty means any answer is fine.
  final List<List<String>> answers;

  /// What the other person says back.
  final String reply;

  const PracticePrompt(
    this.kind,
    this.text,
    this.answers, {
    this.reply = 'Thank you for telling me.',
  });

  factory PracticePrompt.find(String word) =>
      PracticePrompt(PracticeKind.find, 'Find "$word".', [
        [word],
      ], reply: 'You found "$word".');

  factory PracticePrompt.fromJson(Map<String, dynamic> json) => PracticePrompt(
    PracticeKind.values.byName(json['kind'] as String),
    json['text'] as String,
    [
      for (final answer in json['answers'] as List<dynamic>)
        (answer as List<dynamic>).cast<String>(),
    ],
    reply: json['reply'] as String,
  );

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'text': text,
    'answers': answers,
    'reply': reply,
  };
}

/// Words worth finding quickly, because they are useful almost everywhere.
const usefulWords = [
  'want', 'help', 'more', 'stop', 'go', 'like', "don't", 'I', 'you', 'yes', //
  'no', 'all done', 'something else', "something's wrong", 'look', 'feel',
  'where', 'what', 'now', 'eat', 'drink', 'play', 'come', 'different',
];

PracticePrompt _say(List<String> words, String reply) => PracticePrompt(
  PracticeKind.phrase,
  'Say "${words.join(' ')}".',
  [words],
  reply: reply,
);

final List<PracticePrompt> builtInPrompts = [
  // ── Build phrases ───────────────────────────────────────────────────────
  _say(['I', 'want', 'more'], 'Sure, here is some more.'),
  _say(['I', 'want', 'help'], 'Of course. I will help you.'),
  _say(["don't", 'like', 'it'], 'Okay. You do not have to have it.'),
  _say(['I', 'like', 'it'], 'I am glad you like it.'),
  _say(["let's", 'go'], "Okay, let's go."),
  _say(['I', 'want', 'water'], 'Here is your water.'),
  _say(['I', 'feel', 'tired'], "Thank you for telling me. Let's rest."),
  _say(['I', 'feel', 'happy'], 'That is great to hear.'),
  _say(['where', 'is', 'it'], 'It is over here.'),
  _say(['what', 'is', 'that'], "Good question. Let's look at it together."),
  _say(['I', 'want', 'pizza'], 'Pizza sounds good.'),
  _say(['you', 'go', 'now'], 'Okay, I am going.'),
  _say(['stop', 'it'], 'Okay. I will stop.'),
  _say(['I', 'want', 'coffee'], 'One coffee, coming up.'),
  _say(['something else'], 'Sure. What else would you like?'),

  // ── Everyday situations ─────────────────────────────────────────────────
  const PracticePrompt(
    PracticeKind.situation,
    'You can\'t open a jar. What could you say?',
    [
      ['help'],
      ['open'],
      ['Can you help me?'],
    ],
    reply: 'Sure, I can open it for you.',
  ),
  const PracticePrompt(
    PracticeKind.situation,
    'You are thirsty. What could you say?',
    [
      ['drink'],
      ['water'],
      ['juice'],
      ['coffee'],
      ['tea'],
      ['milk'],
      ['thirsty'],
      ['soda'],
      ['lemonade'],
    ],
    reply: 'I will get you something to drink.',
  ),
  const PracticePrompt(
    PracticeKind.situation,
    'Someone is playing music too loudly. What could you say?',
    [
      ['stop'],
      ["don't", 'like'],
      ['music', 'off'],
      ['turn', 'off'],
      ['loud'],
      ['Be quiet, please'],
      ['Turn it down'],
      ['quiet'],
    ],
    reply: 'Sorry about that. I will turn it down.',
  ),
  const PracticePrompt(
    PracticeKind.situation,
    'Your friend says hello. What could you say?',
    [
      ['Hello'],
      ['How are you?'],
      ['Good morning'],
      ['Good afternoon'],
      ['Nice to meet you'],
      ["What's up?"],
    ],
    reply: 'It is so good to see you!',
  ),
  const PracticePrompt(
    PracticeKind.situation,
    'You want to leave a noisy party. What could you say?',
    [
      ['go'],
      ['all done'],
      ['leave'],
      ['home'],
    ],
    reply: 'Okay, we can leave now.',
  ),
  const PracticePrompt(
    PracticeKind.situation,
    'You are at a restaurant, and the waiter asks what you would like to eat.',
    [
      ['pizza'],
      ['hamburger'],
      ['salad'],
      ['soup'],
      ['sandwich'],
      ['chicken'],
      ['fish'],
      ['rice'],
      ['noodles'],
      ['pasta'],
      ['tacos'],
      ['bulgogi'],
      ['bibimbap'],
      ['sushi'],
      ['want'],
    ],
    reply: 'Great choice. It will be ready soon.',
  ),
  const PracticePrompt(
    PracticeKind.situation,
    'Your stomach hurts. What could you say?',
    [
      ["something's wrong"],
      ['feel', 'sick'],
      ['sick'],
      ['stomachache'],
      ['stomach'],
      ['hurt'],
      ["I'm in pain"],
      ['It hurts here'],
      ['I need a doctor'],
      ['help'],
    ],
    reply: "I am sorry. Thank you for telling me. Let's get some help.",
  ),
  const PracticePrompt(
    PracticeKind.situation,
    'Someone gives you the wrong drink. What could you say?',
    [
      ['not'],
      ['different'],
      ['something else'],
      ['no'],
      ["don't", 'want'],
      ['Not what I meant'],
      ['wrong'],
    ],
    reply: 'Oh, I am sorry. I will bring you a different one.',
  ),
  const PracticePrompt(
    PracticeKind.situation,
    'You want to watch a movie with a friend. What could you say?',
    [
      ['watch'],
      ['movie'],
      ['look'],
    ],
    reply: 'A movie sounds fun. Which one?',
  ),
  const PracticePrompt(
    PracticeKind.situation,
    'You did not hear what someone said. What could you say?',
    [
      ['what'],
      ['say', 'more'],
      ['again'],
      ['Please say it again'],
      ["I don't understand"],
      ["I can't hear you"],
    ],
    reply: 'Sure, I will say it again.',
  ),
  const PracticePrompt(
    PracticeKind.situation,
    'Someone stands too close to you. What could you say?',
    [
      ['stop'],
      ["don't"],
      ['go'],
      ['no'],
      ['I need space'],
      ['Leave me alone'],
      ['I want to be alone'],
    ],
    reply: 'I am sorry. I will give you more space.',
  ),
  const PracticePrompt(
    PracticeKind.situation,
    'Your friend helped you carry a box. What could you say?',
    [
      ['Thank you'],
      ["That's great"],
    ],
    reply: 'You are welcome. Any time.',
  ),

  // ── Your turn ───────────────────────────────────────────────────────────
  for (final (question, reply) in const [
    ('What do you like to do?', 'Thanks for telling me.'),
    ('How are you feeling today?', 'Thank you for telling me.'),
    ('What would you like for dinner?', 'Thanks, that is good to know.'),
    ('Who do you like to spend time with?', 'Thank you for telling me.'),
    ('Where would you like to go this weekend?', 'Thanks for telling me.'),
    ('What music or shows do you like?', 'Thanks, that is good to know.'),
    ('Tell me something about your family.', 'Thank you for sharing that.'),
    ('How was your week?', 'Thank you for sharing that.'),
    ('Is there anything you would like to change?', 'Thanks for telling me.'),
    ('What would you like to learn?', 'Thanks, that is good to know.'),
  ])
    PracticePrompt(PracticeKind.open, question, const [], reply: reply),
];
