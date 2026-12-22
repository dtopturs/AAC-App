import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../widgets/app_colors.dart';
import 'practice_rewards.dart';
import 'turtle_view.dart';

/// The turtle, and things it can wear. Tapping one tells the caller, who
/// decides whether it goes on or off.
class DressUpView extends StatefulWidget {
  final List<TurtleItem> choices;
  final Set<TurtleItem> wearing;
  final ValueChanged<TurtleItem> onChoose;

  /// Whether the turtle may move.
  final bool moves;

  const DressUpView({
    super.key,
    required this.choices,
    required this.wearing,
    required this.onChoose,
    required this.moves,
  });

  @override
  State<DressUpView> createState() => _DressUpViewState();
}

class _DressUpViewState extends State<DressUpView> {
  /// It jumps for joy after every change. Both happy moods look the same, and
  /// taking turns starts the jump again.
  var _mood = TurtleMood.resting;
  late var _wearing = {...widget.wearing};

  @override
  void didUpdateWidget(DressUpView old) {
    super.didUpdateWidget(old);
    if (setEquals(_wearing, widget.wearing)) return;
    final putOn = widget.wearing.difference(_wearing).isNotEmpty;
    _wearing = {...widget.wearing};
    if (!putOn) return;
    _mood = _mood == TurtleMood.happy ? TurtleMood.waving : TurtleMood.happy;
  }

  @override
  Widget build(BuildContext context) {
    final moves = widget.moves && !MediaQuery.disableAnimationsOf(context);
    return Material(
      color: AppColors.softPaper,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth, height = constraints.maxHeight;
          final isWide = width > height * 1.1;
          final turtle = Center(
            child: TurtleView(
              // Held still in the middle of a jump, it would look stuck.
              mood: moves ? _mood : TurtleMood.resting,
              size: isWide
                  ? min(height, width * 0.44)
                  : min(width, height * 0.42),
              moves: widget.moves,
              wearing: _wearing,
            ),
          );
          final cards = Expanded(child: _cards());
          return isWide
              ? Row(children: [turtle, cards])
              : Column(children: [turtle, cards]);
        },
      ),
    );
  }

  Widget _cards() => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 10.0;
      final room = constraints.maxWidth - gap;
      // Larger text needs wider cards.
      final narrowest = 112 * MediaQuery.textScalerOf(context).scale(16) / 16;
      final columns = max(
        1,
        min(widget.choices.length, room ~/ (narrowest.clamp(112, 160) + gap)),
      );
      final cardWidth = min(200.0, room / columns - gap);
      // On a low screen, the next cards should at least peek out.
      final pictureHeight = min(
        cardWidth,
        max(80.0, constraints.maxHeight * 0.4),
      );
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(gap),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final item in widget.choices)
                _ItemCard(
                  item,
                  width: cardWidth,
                  pictureHeight: pictureHeight,
                  isWorn: _wearing.contains(item),
                  onTap: () => widget.onChoose(item),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _ItemCard extends StatelessWidget {
  static const _border = 4.0;

  final TurtleItem item;
  final double width;
  final double pictureHeight;
  final bool isWorn;
  final VoidCallback onTap;

  const _ItemCard(
    this.item, {
    required this.width,
    required this.pictureHeight,
    required this.isWorn,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Only breaks between words, never inside a long one.
    final title = Text(
      item.title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 17,
        height: 1.15,
        fontWeight: FontWeight.w600,
        color: AppColors.text,
      ),
    );
    return Semantics(
      button: true,
      selected: isWorn,
      label: item.title,
      excludeSemantics: true,
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Material(
          color: AppColors.paper,
          shape: RoundedRectangleBorder(
            side: BorderSide(
              color: isWorn ? AppColors.speak : AppColors.line,
              // The same width, so that nothing moves when it changes.
              width: _border,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              // Keeps the picture off the border.
              padding: const EdgeInsets.all(_border),
              child: Column(
                children: [
                  Stack(
                    children: [
                      _CloseUp(
                        item,
                        width: width - _border * 2,
                        height: pictureHeight,
                      ),
                      if (isWorn)
                        const Positioned(
                          right: 8,
                          top: 8,
                          child: CircleAvatar(
                            radius: 14,
                            backgroundColor: AppColors.speak,
                            child: Icon(
                              Icons.check_rounded,
                              size: 22,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 6, 4, 10),
                    child: item.title.contains(' ')
                        ? title
                        : FittedBox(fit: BoxFit.scaleDown, child: title),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The part of the turtle where the item is, as large as fits.
class _CloseUp extends StatelessWidget {
  final TurtleItem item;
  final double width;
  final double height;

  const _CloseUp(this.item, {required this.width, required this.height});

  @override
  Widget build(BuildContext context) {
    // Left, top and side of a square, in a turtle that is 1 wide.
    final (left, top, side) = switch (item.spot) {
      TurtleSpot.hat => (0.49, 0.13, 0.51),
      TurtleSpot.glasses => (0.5, 0.32, 0.5),
      TurtleSpot.neck => (0.47, 0.42, 0.53),
      TurtleSpot.shell => (0.06, 0.12, 0.7),
    };
    final whole = height / side;
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFE3F0F4),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: (width - height) / 2 - left * whole,
            top: -top * whole,
            child: TurtleView(size: whole, moves: false, wearing: {item}),
          ),
        ],
      ),
    );
  }
}
