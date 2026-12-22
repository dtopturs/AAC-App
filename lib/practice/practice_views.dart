import 'dart:math';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/aac_models.dart';
import '../services/word_index.dart';
import '../widgets/app_colors.dart';
import '../widgets/control_button.dart';
import '../widgets/highlight.dart';
import '../widgets/localized.dart';
import '../widgets/picture_view.dart';
import 'activities.dart';
import 'practice_controller.dart';
import 'scene_view.dart';
import 'speech_bubble.dart';
import 'turtle_view.dart';

/// The turtle as it is set up: hidden, still or moving.
class PracticeTurtle extends StatelessWidget {
  final PracticeController practice;
  final double size;
  final TurtleMood? mood;

  const PracticeTurtle(
    this.practice, {
    super.key,
    required this.size,
    this.mood,
  });

  @override
  Widget build(BuildContext context) {
    final settings = practice.settings.value;
    if (!settings.showTurtle) return const SizedBox.shrink();
    return TurtleView(
      mood: mood ?? practice.mood,
      size: size,
      moves: !practice.isCalm,
    );
  }
}

/// What the turtle says, as large as there is room for. Tapping says it again.
class PracticeBubble extends StatelessWidget {
  final String text;
  final bool tailBelow;
  final VoidCallback? onTap;

  const PracticeBubble(
    this.text, {
    super.key,
    this.tailBelow = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, constraints) => Align(
        alignment: tailBelow ? Alignment.bottomLeft : Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              // Very narrow text would only be made smaller afterwards.
              maxWidth: max(constraints.maxWidth, 240),
            ),
            child: Semantics(
              button: onTap != null,
              hint: onTap == null ? null : context.l10n.practiceSaysAgain,
              child: GestureDetector(
                onTap: onTap,
                child: SpeechBubble(text, tailBelow: tailBelow),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The top of every step: the turtle, what it says, and the two buttons, which
/// never change places.
class PracticeStage extends StatelessWidget {
  static const _buttonWidth = 84.0;

  final PracticeController practice;
  final double height;

  /// False when the turtle is somewhere below, in the scene.
  final bool hasTurtle;

  const PracticeStage(
    this.practice, {
    super.key,
    required this.height,
    this.hasTurtle = true,
  });

  /// Leaves most of the room to the board.
  static double heightFor(double available) =>
      (available * 0.24).clamp(84.0, 150.0);

  @override
  Widget build(BuildContext context) {
    final session = practice.session!;
    final answered = session.isAnswered;
    final showsTurtle = hasTurtle && practice.settings.value.showTurtle;
    final hint = practice.usesBoard && practice.showsIdeas && !answered;
    return Container(
      height: height,
      margin: const EdgeInsets.only(bottom: 5),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final ideas = hint
              ? practice.ideas.take(width < 620 ? 2 : 3)
              : const <String>[];
          // Small screens keep the words and buttons, and lose the turtle.
          final turtle = min(height, width * 0.2);
          final cardWidth = min(height * 0.85, width * 0.13);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              if (showsTurtle && !(ideas.isNotEmpty && width < 760))
                PracticeTurtle(practice, size: turtle),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    if (height >= 120)
                      FittedBox(fit: BoxFit.scaleDown, child: _Path(practice)),
                    Expanded(
                      child: PracticeBubble(
                        practice.bubble,
                        tailBelow: !hasTurtle,
                        onTap: practice.repeat,
                      ),
                    ),
                  ],
                ),
              ),
              for (final idea in ideas)
                SizedBox(
                  width: cardWidth,
                  child: IdeaCard(
                    idea,
                    index: practice.index,
                    onTap: () => practice.choose(idea),
                  ),
                ),
              if (!answered)
                SizedBox(
                  width: _buttonWidth,
                  child: ControlButton(
                    Icons.lightbulb_rounded,
                    context.l10n.practiceHelpMe,
                    onTap: practice.canHelp ? practice.helpMe : null,
                  ),
                ),
              SizedBox(
                width: _buttonWidth,
                child: ControlButton(
                  answered
                      ? Icons.arrow_forward_rounded
                      : Icons.skip_next_rounded,
                  answered ? context.l10n.next : context.l10n.practiceSkip,
                  color: answered ? AppColors.speak : null,
                  onTap: practice.next,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// How far along the round is. What was said stays on the way behind.
class _Path extends StatelessWidget {
  static const _size = 32.0;

  final PracticeController practice;

  const _Path(this.practice);

  @override
  Widget build(BuildContext context) {
    final session = practice.session!;
    final results = session.results;
    return Semantics(
      label: context.l10n.practiceStep(session.number, session.steps.length),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < session.steps.length; i++) ...[
              if (i > 0) Container(width: 18, height: 4, color: AppColors.line),
              Container(
                width: _size,
                height: _size,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < results.length ? AppColors.paper : AppColors.line,
                  border: Border.all(
                    color: i == session.number - 1
                        ? AppColors.speak
                        : AppColors.line,
                    width: 3,
                  ),
                ),
                child: i < results.length
                    ? PictureView(results[i].word?.picture)
                    : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A picture to answer with.
class IdeaCard extends StatelessWidget {
  final String idea;
  final WordIndex index;
  final bool isSuggested;
  final VoidCallback? onTap;

  const IdeaCard(
    this.idea, {
    super.key,
    required this.index,
    this.isSuggested = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final buttons = index.wordsIn(idea);
    final text = index.textOf(
      idea,
      Localizations.localeOf(context).languageCode,
    );
    final picture = buttons.reversed
        .map((button) => button.picture)
        .nonNulls
        .firstOrNull;
    final color = AppColors.forWordType(
      buttons.lastOrNull?.wordType ?? WordType.other,
    );
    return Highlight(
      on: isSuggested,
      child: Semantics(
        button: true,
        label: text,
        excludeSemantics: true,
        onTap: onTap,
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: LayoutBuilder(
                builder: (_, constraints) => Column(
                  spacing: 3,
                  children: [
                    if (picture != null)
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.paper,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: PictureView(picture),
                        ),
                      ),
                    SizedBox(
                      height: picture == null
                          ? constraints.maxHeight
                          : (constraints.maxHeight * 0.24).clamp(18.0, 52.0),
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          text,
                          style: TextStyle(
                            fontSize: (constraints.maxHeight * 0.17).clamp(
                              15.0,
                              32.0,
                            ),
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The large pictures that take the place of the board.
class PracticeChoices extends StatelessWidget {
  final PracticeController practice;

  const PracticeChoices(this.practice, {super.key});

  @override
  Widget build(BuildContext context) =>
      practice.session!.step.kind == ActivityKind.thisOrThat
      ? _pair(context.l10n)
      : _scene(context.l10n);

  Widget _card(String idea) => IdeaCard(
    idea,
    index: practice.index,
    isSuggested: practice.suggested == idea,
    onTap: practice.session!.isAnswered ? null : () => practice.choose(idea),
  );

  Widget _pair(AppLocalizations l10n) {
    final session = practice.session!;
    final said = session.isAnswered ? session.results.last.shown : null;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        for (final idea in practice.ideas)
          Expanded(
            flex: 3,
            child: AnimatedOpacity(
              // The other one steps back a little once one is picked.
              opacity:
                  !session.isAnswered ||
                      idea.toLowerCase() == said?.label.en.toLowerCase()
                  ? 1
                  : 0.35,
              duration: const Duration(milliseconds: 250),
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: _card(idea),
              ),
            ),
          ),
        Expanded(
          child: _MoreButtons([
            (Icons.close_rounded, l10n.practiceNeither, practice.chooseNeither),
            (Icons.apps_rounded, l10n.practiceOtherWords, practice.openBoard),
          ], enabled: !session.isAnswered),
        ),
      ],
    );
  }

  Widget _scene(AppLocalizations l10n) {
    final session = practice.session!;
    final answered = session.isAnswered;
    final results = session.results;
    // Someone could be in the middle of a mix, with other steps before this.
    final items = [
      for (final result in results)
        if (result.step.place == session.step.place) result.shown?.picture,
    ];
    final scene = LayoutBuilder(
      builder: (_, constraints) => Stack(
        fit: StackFit.expand,
        children: [
          SceneView(
            place: session.step.place!,
            items: items,
            moves: !practice.isCalm,
          ),
          Positioned(
            left: 8,
            bottom: 2,
            child: PracticeTurtle(
              practice,
              size: min(
                constraints.maxHeight * 0.72,
                constraints.maxWidth * 0.28,
              ),
            ),
          ),
        ],
      ),
    );
    final cards = [for (final idea in practice.ideas) _card(idea)];
    final more = _MoreButtons([
      if (practice.hasMoreIdeas)
        (Icons.autorenew_rounded, l10n.practiceMoreIdeas, practice.moreIdeas),
      (Icons.apps_rounded, l10n.practiceOtherWords, practice.openBoard),
    ], enabled: !answered);
    return LayoutBuilder(
      builder: (_, constraints) {
        // Side by side where there is no height for both.
        final isLow = constraints.maxHeight < 330;
        final choices = Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            for (final card in cards) Expanded(child: card),
            Expanded(child: more),
          ],
        );
        return Flex(
          direction: isLow ? Axis.horizontal : Axis.vertical,
          spacing: 8,
          children: [
            Expanded(flex: isLow ? 2 : 5, child: scene),
            // Afterwards there is only the scene to look at.
            if (!answered) Expanded(flex: 3, child: choices),
          ],
        );
      },
    );
  }
}

/// Ways to answer with something that isn't in the pictures.
class _MoreButtons extends StatelessWidget {
  final List<(IconData, String, VoidCallback)> buttons;
  final bool enabled;

  const _MoreButtons(this.buttons, {required this.enabled});

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 8,
      children: [
        for (final (icon, label, onTap) in buttons)
          Expanded(
            child: SizedBox(
              width: double.infinity,
              child: ControlButton(icon, label, onTap: enabled ? onTap : null),
            ),
          ),
      ],
    );
  }
}
