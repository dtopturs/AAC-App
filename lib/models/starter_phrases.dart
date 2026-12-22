import '../services/word_index.dart';
import 'phrase.dart';

const _groups = {
  'Help': [
    'I need help',
    'I need a break',
    'I need the bathroom',
    'Please wait',
    'It hurts',
    'I feel sick',
    'Please call my family',
    "I don't understand",
    'Please say that again',
  ],
  'Every day': [
    'Yes please',
    'No thank you',
    'I am hungry',
    'I am thirsty',
    'I am tired',
    'I want to go home',
    'What are we doing today',
    'I want something else',
    'I am finished',
  ],
  'Meeting people': [
    'Hello',
    'Nice to meet you',
    'How are you',
    'I am good',
    'I use this to talk',
    'Please give me time to answer',
    'Thank you',
    'Goodbye',
  ],
};

/// Phrases to begin with. All of them can be changed or deleted.
List<Phrase> starterPhrases(WordIndex index) => [
  for (final MapEntry(key: group, value: texts) in _groups.entries)
    for (final text in texts) Phrase(index.wordsIn(text), group: group),
];
