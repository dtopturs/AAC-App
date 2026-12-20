import 'package:flutter/material.dart';

import '../widgets/app_colors.dart';
import '../widgets/control_button.dart';
import '../widgets/frame_look.dart';
import 'practice_prompts.dart';
import 'practice_session.dart';

/// Where someone chooses what to practice.
class PracticeMenu extends StatelessWidget {
  /// Null means a mix of everything.
  final ValueChanged<PracticeKind?> onStart;

  const PracticeMenu({super.key, required this.onStart});

  @override
  Widget build(BuildContext context) {
    const icons = {
      PracticeKind.find: Icons.search_rounded,
      PracticeKind.phrase: Icons.view_week_rounded,
      PracticeKind.situation: Icons.groups_rounded,
      PracticeKind.open: Icons.forum_rounded,
    };
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          _MenuCard(
            icon: Icons.play_arrow_rounded,
            title: 'Start practicing',
            detail: 'Five short prompts, with a bit of everything',
            color: AppColors.speak,
            onTap: () => onStart(null),
          ),
          for (final kind in PracticeKind.values)
            _MenuCard(
              icon: icons[kind]!,
              title: kind.title,
              detail: kind.detail,
              onTap: () => onStart(kind),
            ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              'Take as long as you like. You can stop at any time, and nothing '
              'you say is wrong.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: FrameLook.of(context).onFrame,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;
  final Color? color;
  final VoidCallback onTap;

  const _MenuCard({
    required this.icon,
    required this.title,
    required this.detail,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = color == null ? AppColors.text : Colors.white;
    return Material(
      color: color ?? AppColors.paper,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            spacing: 20,
            children: [
              Icon(icon, size: 40, color: foreground),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        color: foreground,
                      ),
                    ),
                    Text(
                      detail,
                      style: TextStyle(fontSize: 16, color: foreground),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The current prompt, above the board.
class PracticeBar extends StatelessWidget {
  static const height = 84.0;

  final PracticeSession session;

  /// The answer, once every other hint has been used.
  final String? answer;
  final VoidCallback onRepeat;
  final VoidCallback onHint;
  final VoidCallback onNext;

  const PracticeBar({
    super.key,
    required this.session,
    required this.answer,
    required this.onRepeat,
    required this.onHint,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final answered = session.isAnswered;
    final hints = session.prompt.answers.isNotEmpty;
    Widget sized(Widget child) => SizedBox(width: 84, child: child);
    return Container(
      height: height,
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 5,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: answered
                    ? const Color(0xFFDDF3E1)
                    : const Color(0xFFFFF4D6),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${session.number} of ${session.prompts.length}',
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.quietText,
                      ),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            answered
                                ? session.prompt.reply
                                : answer == null
                                ? session.prompt.text
                                : '${session.prompt.text}\n'
                                      'You could say: $answer',
                            style: const TextStyle(
                              fontSize: 20,
                              height: 1.2,
                              fontWeight: FontWeight.w500,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!answered) ...[
            sized(
              ControlButton(Icons.replay_rounded, 'Repeat', onTap: onRepeat),
            ),
            if (hints)
              sized(
                ControlButton(
                  Icons.lightbulb_rounded,
                  'Hint',
                  onTap: session.hint < PracticeSession.maxHint ? onHint : null,
                ),
              ),
          ],
          sized(
            ControlButton(
              answered ? Icons.arrow_forward_rounded : Icons.skip_next_rounded,
              answered ? 'Next' : 'Skip',
              color: answered ? AppColors.speak : null,
              onTap: onNext,
            ),
          ),
        ],
      ),
    );
  }
}

/// How a round went, in plain words.
class PracticeSummary extends StatelessWidget {
  final PracticeSession session;
  final VoidCallback onAgain;
  final VoidCallback onDone;

  const PracticeSummary({
    super.key,
    required this.session,
    required this.onAgain,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final own = session.onTheirOwn;
    final hints = session.withHints;
    String count(int number) => number == 1 ? '1 prompt' : '$number prompts';
    return Center(
      child: SingleChildScrollView(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.paper,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            spacing: 14,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 64,
                color: AppColors.speak,
              ),
              const Text(
                'Practice finished',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
              ),
              Text(
                [
                  if (own > 0) 'You answered ${count(own)} on your own.',
                  if (hints > 0) 'You answered ${count(hints)} with a hint.',
                  if (own + hints == 0) 'Thank you for trying it out.',
                ].join('\n'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 19),
              ),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: onDone,
                    child: const Text('Back to talking'),
                  ),
                  FilledButton(
                    onPressed: onAgain,
                    child: const Text('Practice again'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
