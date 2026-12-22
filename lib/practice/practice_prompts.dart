/// A question a helper added.
class PracticePrompt {
  /// Shown and read aloud.
  final String text;

  /// Ideas to show, each as the words on its buttons. Any other answer is fine
  /// too.
  final List<List<String>> answers;

  /// What the other person says back.
  final String reply;

  const PracticePrompt(this.text, this.answers, {this.reply = usualReply});

  /// Saved when the helper wrote none. It is shown in the app's language.
  static const usualReply = 'Thank you for telling me.';
  bool get hasUsualReply => reply == usualReply;

  factory PracticePrompt.fromJson(Map<String, dynamic> json) =>
      PracticePrompt(json['text'] as String, [
        for (final answer in json['answers'] as List<dynamic>)
          (answer as List<dynamic>).cast<String>(),
      ], reply: json['reply'] as String);

  Map<String, dynamic> toJson() => {
    // Earlier versions of the app need to know the kind.
    'kind': answers.isEmpty ? 'open' : 'situation',
    'text': text,
    'answers': answers,
    'reply': reply,
  };
}
