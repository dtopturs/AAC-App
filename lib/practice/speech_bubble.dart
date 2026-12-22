import 'package:flutter/material.dart';

/// What the turtle says, with a little tail pointing at it.
class SpeechBubble extends StatelessWidget {
  static const _tail = 18.0;

  final String text;
  final double fontSize;

  /// Whether the turtle is below the bubble instead of to its left.
  final bool tailBelow;

  const SpeechBubble(
    this.text, {
    super.key,
    this.fontSize = 24,
    this.tailBelow = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: CustomPaint(
        painter: _BubblePainter(tailBelow),
        child: Padding(
          padding: tailBelow
              ? const EdgeInsets.fromLTRB(22, 12, 22, 12 + _tail)
              : const EdgeInsets.fromLTRB(22 + _tail, 14, 22, 16),
          child: Text(
            text,
            style: TextStyle(
              fontSize: fontSize,
              height: 1.25,
              fontWeight: FontWeight.w600,
              color: _BubblePainter._ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  static const _ink = Color(0xFF2A2622);

  final bool tailBelow;

  const _BubblePainter(this.tailBelow);

  @override
  void paint(Canvas canvas, Size size) {
    const tail = SpeechBubble._tail;
    final box = Path()
      ..addRRect(
        RRect.fromLTRBR(
          tailBelow ? 2 : tail,
          2,
          size.width - 2,
          size.height - (tailBelow ? tail : 2),
          const Radius.circular(22),
        ),
      );
    final Path point;
    if (tailBelow) {
      final edge = size.height - tail;
      point = Path()
        ..moveTo(44, edge - 6)
        ..quadraticBezierTo(48, edge + 6, 38, size.height - 2)
        ..quadraticBezierTo(60, edge + 8, 66, edge - 6)
        ..close();
    } else {
      final middle = size.height * 0.55;
      point = Path()
        ..moveTo(tail + 6, middle - 11)
        ..quadraticBezierTo(tail - 4, middle + 4, 2, middle + 9)
        ..quadraticBezierTo(tail - 2, middle + 12, tail + 6, middle + 9)
        ..close();
    }
    final bubble = Path.combine(PathOperation.union, box, point);
    canvas
      ..drawPath(bubble, Paint()..color = Colors.white)
      ..drawPath(
        bubble,
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_BubblePainter old) => old.tailBelow != tailBelow;
}
