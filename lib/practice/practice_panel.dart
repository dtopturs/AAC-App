import 'package:flutter/material.dart';

import '../models/aac_models.dart';
import '../widgets/app_colors.dart';
import '../widgets/localized.dart';
import '../widgets/picture_view.dart';
import 'activities.dart';
import 'confetti.dart';
import 'postcard.dart';
import 'postcard_view.dart';
import 'practice_controller.dart';
import 'practice_log.dart';
import 'practice_views.dart';
import 'turtle_view.dart';

/// What is shown between rounds: the menu, the postcard, and all postcards so
/// far.
class PracticePanel extends StatefulWidget {
  final PracticeController practice;

  /// Null means a mix.
  final ValueChanged<ActivityKind?> onStart;
  final VoidCallback onDone;

  const PracticePanel({
    super.key,
    required this.practice,
    required this.onStart,
    required this.onDone,
  });

  @override
  State<PracticePanel> createState() => _PracticePanelState();
}

class _PracticePanelState extends State<PracticePanel> {
  bool _showsAlbum = false;

  PracticeController get practice => widget.practice;
  PracticeLog get log => practice.log;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: log,
      builder: (_, _) => _showsAlbum
          ? _album()
          : practice.isFinished
          ? _finished()
          : _menu(),
    );
  }

  void _show({required bool album}) => setState(() => _showsAlbum = album);

  // ── The menu ──────────────────────────────────────────────────────────────

  Widget _menu() {
    final kinds = [
      for (final kind in ActivityKind.values)
        if (kind != ActivityKind.question || log.ownPrompts.isNotEmpty) kind,
    ];
    final hasPostcards = log.postcards.isNotEmpty;
    return LayoutBuilder(
      builder: (_, constraints) {
        final isWide = constraints.maxWidth >= 620;
        final header = SizedBox(
          height: (constraints.maxHeight * 0.24).clamp(90.0, 150.0),
          child: LayoutBuilder(
            builder: (_, header) => Row(
              children: [
                PracticeTurtle(
                  practice,
                  size: header.maxHeight,
                  mood: TurtleMood.waving,
                ),
                Expanded(child: PracticeBubble(context.l10n.turtleHello)),
                if (hasPostcards)
                  SizedBox(
                    width: 150,
                    child: _PanelButton(
                      Icons.photo_library_rounded,
                      context.l10n.postcards,
                      onTap: () => _show(album: true),
                    ),
                  ),
              ],
            ),
          ),
        );
        final play = _MenuCard(
          title: context.l10n.practicePlay,
          detail: context.l10n.practicePlayDetail,
          color: AppColors.speak,
          onTap: () => widget.onStart(null),
          picture: const FittedBox(
            child: Icon(Icons.play_arrow_rounded, color: Colors.white),
          ),
        );
        final cards = [
          for (final kind in kinds)
            _MenuCard(
              title: kind.title.on(context),
              detail: kind.detail.on(context),
              onTap: () => widget.onStart(kind),
              picture: _picture(kind),
            ),
        ];
        Widget row(List<Widget> cards) => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [for (final card in cards) Expanded(child: card)],
        );
        final rows = [
          for (var i = 0; i < cards.length; i += isWide ? 3 : 2)
            cards.skip(i).take(isWide ? 3 : 2).toList(),
        ];
        // Play comes first, and is as tall as all the others together.
        final grid = isWide
            ? row([
                play,
                Column(
                  spacing: 8,
                  children: [
                    for (var i = 0; i < cards.length; i += 2)
                      Expanded(child: row(cards.skip(i).take(2).toList())),
                  ],
                ),
              ])
            : Column(
                spacing: 8,
                children: [
                  Expanded(child: play),
                  for (final cards in rows) Expanded(child: row(cards)),
                ],
              );
        final gridRows = isWide ? (cards.length / 2).ceil() : rows.length + 1;
        final height = [
          constraints.maxHeight - (header.height ?? 0) - 8,
          gridRows * 130.0,
        ].reduce((a, b) => a > b ? a : b);
        return SingleChildScrollView(
          child: Column(
            spacing: 8,
            children: [
              header,
              SizedBox(height: height, child: grid),
            ],
          ),
        );
      },
    );
  }

  Widget _picture(ActivityKind kind) {
    final words = switch (kind) {
      ActivityKind.thisOrThat => ['pizza', 'sushi'],
      ActivityKind.dayOut => ['bus', 'cafe'],
      ActivityKind.wordHunt => ['look'],
      // In the order of the language.
      ActivityKind.makeIt =>
        practice.settings.value.language == AppLanguage.korean
            ? ['music', 'listen']
            : ['I', 'want', 'music'],
      ActivityKind.question => ['ask'],
    };
    return Row(
      spacing: 6,
      children: [
        for (final word in words)
          Expanded(
            child: PictureView(
              practice.index.placeOfWord(word)?.button.picture,
            ),
          ),
      ],
    );
  }

  // ── The postcard ───────────────────────────────────────────────────────────

  Widget _finished() {
    final postcard = practice.postcard;
    return Stack(
      fit: StackFit.expand,
      children: [
        LayoutBuilder(
          builder: (_, constraints) {
            final isLow = constraints.maxHeight < 360;
            final bubble = SizedBox(
              height: isLow ? 56 : 84,
              child: PracticeBubble(practice.bubble, tailBelow: true),
            );
            final besideTurtle =
                postcard != null &&
                constraints.maxWidth >= 620 &&
                practice.settings.value.showTurtle;
            final buttons = [
              _PanelButton(
                Icons.replay_rounded,
                context.l10n.practiceAgain,
                color: AppColors.speak,
                onTap: () => widget.onStart(practice.session?.kind),
              ),
              _PanelButton(
                Icons.photo_library_rounded,
                context.l10n.postcards,
                onTap: () => _show(album: true),
              ),
              _PanelButton(
                Icons.chat_bubble_rounded,
                context.l10n.practiceBack,
                onTap: widget.onDone,
              ),
            ];
            return Column(
              spacing: 8,
              children: [
                if (!besideTurtle) bubble,
                Expanded(
                  child: postcard != null
                      ? _postcard(postcard, besideTurtle ? bubble : null)
                      : LayoutBuilder(
                          builder: (_, box) => Center(
                            child: PracticeTurtle(
                              practice,
                              size: box.biggest.shortestSide,
                            ),
                          ),
                        ),
                ),
                SizedBox(
                  height: isLow ? 56 : 76,
                  child: Row(
                    spacing: 8,
                    children: [
                      for (final button in buttons) Expanded(child: button),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        Confetti(moves: !practice.isCalm),
      ],
    );
  }

  /// With [bubble], the turtle that says it stands beside the card.
  Widget _postcard(Postcard card, Widget? bubble) => Row(
    spacing: 12,
    children: [
      if (bubble != null)
        Expanded(
          flex: 2,
          child: Column(
            children: [
              bubble,
              Expanded(
                child: LayoutBuilder(
                  builder: (_, constraints) => PracticeTurtle(
                    practice,
                    size: constraints.biggest.shortestSide,
                  ),
                ),
              ),
            ],
          ),
        ),
      Expanded(
        flex: 3,
        child: FittedBox(
          child: PostcardView(
            card: card,
            width: 480,
            onTap: () => practice.speakPostcard(card),
          ),
        ),
      ),
    ],
  );

  // ── All postcards ───────────────────────────────────────────────────────

  Widget _album() => PostcardAlbum(
    cards: log.postcards,
    onSpeak: practice.speakPostcard,
    onClose: () => _show(album: false),
  );
}

/// One way to practice, shown as a picture.
class _MenuCard extends StatelessWidget {
  final String title;
  final String detail;
  final Widget picture;
  final Color? color;
  final VoidCallback onTap;

  const _MenuCard({
    required this.title,
    required this.detail,
    required this.picture,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = color == null ? AppColors.text : Colors.white;
    return Semantics(
      button: true,
      label: '$title. $detail',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: color ?? AppColors.paper,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              spacing: 6,
              children: [
                Expanded(child: picture),
                SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: foreground,
                          ),
                        ),
                        Text(
                          detail,
                          style: TextStyle(fontSize: 15, color: foreground),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A wide button with its icon beside the words.
class _PanelButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _PanelButton(
    this.icon,
    this.label, {
    this.color = AppColors.control,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  spacing: 10,
                  children: [
                    Icon(icon, size: 30, color: Colors.white),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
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
