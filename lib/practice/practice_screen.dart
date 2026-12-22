import 'package:flutter/material.dart';

import '../services/word_index.dart';
import '../widgets/app_colors.dart';
import 'practice_log.dart';
import 'practice_prompts.dart';

/// For helpers: what was said in practice, and adding their own questions.
class PracticeProgressScreen extends StatelessWidget {
  final PracticeLog log;
  final WordIndex index;

  const PracticeProgressScreen({
    super.key,
    required this.log,
    required this.index,
  });

  Future<void> _save(BuildContext context, Future<void> change) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await change;
    } catch (e) {
      debugPrint('Saving practice failed: $e');
      messenger.showSnackBar(
        const SnackBar(
          content: Text('That change could not be saved on this device.'),
        ),
      );
    }
  }

  /// Changes [old], or adds a new question if it is null.
  Future<void> _edit(BuildContext context, [PracticePrompt? old]) async {
    final prompt = await showDialog<PracticePrompt>(
      context: context,
      builder: (_) => _PromptDialog(index: index, prompt: old),
    );
    if (prompt == null || !context.mounted) return;
    await _save(
      context,
      old == null ? log.addPrompt(prompt) : log.changePrompt(old, prompt),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Practice')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add a question'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListenableBuilder(
              listenable: log,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  const _Title('Your own questions'),
                  if (log.ownPrompts.isEmpty)
                    const _Quiet(
                      'Add questions about real life, such as "What do you want '
                      'to do on Saturday?" They are mixed in with the others.',
                    ),
                  for (final prompt in log.ownPrompts)
                    ListTile(
                      onTap: () => _edit(context, prompt),
                      title: Text(prompt.text),
                      subtitle: Text(
                        prompt.answers.isEmpty
                            ? 'Any answer'
                            : prompt.answers
                                  .map((answer) => answer.join(' '))
                                  .join(', or '),
                      ),
                      trailing: IconButton(
                        tooltip: 'Delete',
                        onPressed: () =>
                            _save(context, log.removePrompt(prompt)),
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    ),
                  const _Title('Words they chose most'),
                  if (log.favoriteWords.isEmpty) const _Quiet('Nothing yet.'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final MapEntry(key: word, value: count)
                            in log.favoriteWords)
                          Chip(label: Text('$word ($count)')),
                      ],
                    ),
                  ),
                  const _Title('Recent practice'),
                  if (log.rounds.isEmpty) const _Quiet('Nothing yet.'),
                  for (final round in log.rounds.take(20))
                    _roundTile(round, words.formatFullDate(round.time)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Plain facts about one round, with no scores or judging.
  Widget _roundTile(PracticeRound round, String date) {
    final facts = [
      if (round.onTheirOwn > 0) '${round.onTheirOwn} on their own',
      if (round.withHints > 0) '${round.withHints} with help',
      if (round.skipped > 0) '${round.skipped} skipped',
    ].join(', ');
    // Rounds from earlier versions have no title.
    final untitled = round.title.isEmpty;
    return ListTile(
      title: Text(untitled ? date : round.title),
      subtitle: Text(
        [
          if (!untitled) date,
          if (round.words.isNotEmpty) round.words.join(', '),
          if (facts.isNotEmpty) facts,
        ].join('\n'),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  final String text;

  const _Title(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.control,
        ),
      ),
    ),
  );
}

class _Quiet extends StatelessWidget {
  final String text;

  const _Quiet(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(text, style: const TextStyle(color: AppColors.quietText)),
  );
}

class _PromptDialog extends StatefulWidget {
  final WordIndex index;

  /// Null for a new question.
  final PracticePrompt? prompt;

  const _PromptDialog({required this.index, this.prompt});

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  late final _question = TextEditingController(text: widget.prompt?.text);
  late final _answers = TextEditingController(
    text: widget.prompt?.answers.map((answer) => answer.join(' ')).join(', '),
  );
  late final _reply = TextEditingController(text: widget.prompt?.reply);
  String? _questionError;
  String? _answerError;

  @override
  void dispose() {
    _question.dispose();
    _answers.dispose();
    _reply.dispose();
    super.dispose();
  }

  void _save() {
    final question = _question.text.trim();
    final answers = <List<String>>[];
    String? missing;
    for (final answer in _answers.text.split(',')) {
      if (answer.trim().isEmpty) continue;
      final words = _split(answer);
      if (words == null) {
        missing = answer.trim();
      } else {
        answers.add(words);
      }
    }
    setState(() {
      _questionError = question.isEmpty ? 'This is needed' : null;
      _answerError = missing == null
          ? null
          : '"$missing" uses a word that is not on the boards';
    });
    if (_questionError != null || _answerError != null) return;
    final reply = _reply.text.trim();
    Navigator.pop(
      context,
      PracticePrompt(
        question,
        answers,
        reply: reply.isEmpty ? 'Thank you for telling me.' : reply,
      ),
    );
  }

  /// Splits an answer into buttons, trying longer labels such as "all done"
  /// first. Null if some word has no button.
  List<String>? _split(String answer) {
    final words = answer.trim().split(RegExp(' +'));
    final found = <String>[];
    for (var start = 0; start < words.length;) {
      var end = words.length;
      while (end > start &&
          widget.index.placeOfWord(words.sublist(start, end).join(' ')) ==
              null) {
        end--;
      }
      if (end == start) return null;
      found.add(
        widget.index
            .placeOfWord(words.sublist(start, end).join(' '))!
            .button
            .label
            .en,
      );
      start = end;
    }
    return found;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.prompt == null ? 'Add a question' : 'Change question'),
      content: SizedBox(
        width: 460,
        child: Column(
          spacing: 14,
          children: [
            TextField(
              controller: _question,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Question or situation',
                errorText: _questionError,
              ),
            ),
            TextField(
              controller: _answers,
              decoration: InputDecoration(
                labelText: 'Ideas to show, separated by commas (optional)',
                helperText: 'Any other answer is fine too.',
                errorText: _answerError,
              ),
            ),
            TextField(
              controller: _reply,
              decoration: const InputDecoration(
                labelText: 'What the app says back (optional)',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(widget.prompt == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}
