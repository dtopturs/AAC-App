import 'dart:math';

import 'package:flutter/material.dart';

import '../widgets/app_colors.dart';
import '../widgets/localized.dart';
import '../widgets/picture_view.dart';
import 'activities.dart';
import 'postcard.dart';
import 'turtle_view.dart';

const _paper = Color(0xFFFDF9F0);
const _paperEdge = Color(0xFFD9CDBB);
const _pen = Color(0xFF34435E);
const _postmark = Color(0xFFA79C8E);

/// Behind the pictures. The color helps to tell the places apart in the album.
Color _tint(Place? place) => switch (place) {
  Place.cafe => const Color(0xFFF1DCC2),
  Place.movie => const Color(0xFFDDD5EA),
  Place.shop => const Color(0xFFFBE3A6),
  Place.bus => const Color(0xFFCDE4F0),
  Place.doctor => const Color(0xFFCFE8DC),
  Place.party => const Color(0xFFF8D3D6),
  null => const Color(0xFFE6EBCB),
};

/// A memory of a round, like a postcard from a trip.
class PostcardView extends StatelessWidget {
  final Postcard card;
  final double width;
  final VoidCallback? onTap;

  const PostcardView({
    super.key,
    required this.card,
    this.width = 420,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: card.spoken,
      excludeSemantics: true,
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Material(
          color: _paper,
          shape: RoundedRectangleBorder(
            side: const BorderSide(color: _paperEdge, width: 1.5),
            borderRadius: BorderRadius.circular(4),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: LayoutBuilder(
              builder: (context, constraints) =>
                  _content(context, constraints.maxWidth / 420),
            ),
          ),
        ),
      ),
    );
  }

  /// Everything grows with the card, as on a real one. [scale] is 1 at 420.
  Widget _content(BuildContext context, double scale) {
    final words = card.words.take(3).toList();
    final date = MaterialLocalizations.of(context).formatShortDate(card.time);
    return Padding(
      padding: EdgeInsets.all(16 * scale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12 * scale,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2 * scale,
                  children: [
                    Text(
                      card.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 27 * scale,
                        height: 1.15,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w600,
                        color: _pen,
                      ),
                    ),
                    Text(
                      date,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15 * scale,
                        fontStyle: FontStyle.italic,
                        color: AppColors.quietText,
                      ),
                    ),
                  ],
                ),
              ),
              _Stamp(scale),
            ],
          ),
          if (words.isNotEmpty)
            Container(
              color: _tint(card.place),
              padding: EdgeInsets.all(10 * scale),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 10 * scale,
                children: [
                  for (final word in words)
                    // As wide as if there were three, so that a single picture
                    // doesn't become huge.
                    SizedBox(width: 112 * scale, child: _word(word, scale)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _word(PostcardWord word, double scale) => Column(
    spacing: 6 * scale,
    children: [
      if (word.picture != null)
        Container(
          height: 104 * scale,
          width: 112 * scale,
          padding: EdgeInsets.all(8 * scale),
          color: AppColors.paper,
          child: PictureView(word.picture),
        ),
      Text(
        word.text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 19 * scale,
          height: 1.15,
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w600,
          color: _pen,
        ),
      ),
    ],
  );
}

/// A stamp with the turtle on it, already used for the trip.
class _Stamp extends StatelessWidget {
  final double scale;

  const _Stamp(this.scale);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 118 * scale,
      height: 74 * scale,
      child: CustomPaint(
        foregroundPainter: const _PostmarkPainter(),
        child: Align(
          alignment: Alignment.centerRight,
          child: Transform.rotate(
            // Nobody sticks one on perfectly straight.
            angle: 0.035,
            child: CustomPaint(
              painter: const _StampPainter(),
              child: Padding(
                padding: EdgeInsets.all(8 * scale),
                child: TurtleView(size: 54 * scale, moves: false),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paper with little round bites out of its edge.
class _StampPainter extends CustomPainter {
  const _StampPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const bites = 8;
    final step = size.width / bites;
    var holes = Path();
    for (var i = 0; i <= bites; i++) {
      for (final center in [
        Offset(i * step, 0),
        Offset(i * step, size.height),
        Offset(0, i * step),
        Offset(size.width, i * step),
      ]) {
        holes.addOval(Rect.fromCircle(center: center, radius: step * 0.27));
      }
    }
    final stamp = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      holes,
    );
    canvas
      ..drawPath(stamp, Paint()..color = AppColors.paper)
      ..drawPath(
        stamp,
        Paint()
          ..color = _paperEdge
          ..style = PaintingStyle.stroke,
      )
      ..drawRect(
        (Offset.zero & size).deflate(step * 0.75),
        Paint()..color = const Color(0xFFBFE0EC),
      );
  }

  @override
  bool shouldRepaint(_StampPainter old) => false;
}

/// The mark of the post office: half a ring and three wavy lines.
class _PostmarkPainter extends CustomPainter {
  const _PostmarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.height / 74;
    final pen = Paint()
      ..color = _postmark
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6 * unit;
    for (var line = 0; line < 3; line++) {
      final y = (25 + line * 11) * unit;
      final path = Path()..moveTo(2 * unit, y);
      for (var wave = 0; wave < 3; wave++) {
        path.relativeCubicTo(
          6 * unit,
          -7 * unit,
          11 * unit,
          7 * unit,
          17 * unit,
          0,
        );
      }
      canvas.drawPath(path, pen);
    }
  }

  @override
  bool shouldRepaint(_PostmarkPainter old) => false;
}

/// All postcards, to look at again or to show to someone.
class PostcardAlbum extends StatelessWidget {
  /// Newest first.
  final List<Postcard> cards;
  final ValueChanged<Postcard> onSpeak;
  final VoidCallback onClose;

  const PostcardAlbum({
    super.key,
    required this.cards,
    required this.onSpeak,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.softPaper,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              spacing: 16,
              children: [
                FilledButton.icon(
                  onPressed: onClose,
                  icon: const Icon(Icons.arrow_back_rounded, size: 28),
                  label: Text(context.l10n.back),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(110, 64),
                    backgroundColor: AppColors.control,
                    foregroundColor: Colors.white,
                    textStyle: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      context.l10n.postcards,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: cards.isEmpty ? const _NoCards() : _grid(cards)),
        ],
      ),
    );
  }

  Widget _grid(List<Postcard> cards) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 14.0;
      final columns = max(1, constraints.maxWidth ~/ 300);
      // One card alone in a wide album would be too large to see at once.
      final cardWidth = min(
        460.0,
        (constraints.maxWidth - gap * (columns + 1)) / columns,
      );
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(gap, 4, gap, gap),
        itemCount: (cards.length / columns).ceil(),
        separatorBuilder: (_, _) => const SizedBox(height: gap),
        itemBuilder: (_, row) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: columns == 1
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          spacing: gap,
          children: [
            for (final card in cards.skip(row * columns).take(columns))
              PostcardView(
                card: card,
                width: cardWidth,
                onTap: () => onSpeak(card),
              ),
          ],
        ),
      );
    },
  );
}

class _NoCards extends StatelessWidget {
  const _NoCards();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const TurtleView(size: 130),
            Text(
              context.l10n.postcardsEmpty,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, color: AppColors.text),
            ),
          ],
        ),
      ),
    );
  }
}
