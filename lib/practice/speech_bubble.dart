import 'package:flutter/material.dart';

/// What the turtle says, with a little tail pointing at it.
class SpeechBubble extends StatelessWidget {
  static const _tail = 18.0;

  final String text;
  final double fontSize;

  /// Whether the turtle is on the right of the bubble instead of the left.
  final bool tailOnRight;

  const SpeechBubble(
    this.text, {
    super.key,
    this.fontSize = 24,
    this.tailOnRight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: CustomPaint(
        painter: _BubblePainter(tailOnRight),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            tailOnRight ? 22 : 22 + _tail,
            14,
            tailOnRight ? 22 + _tail : 22,
            16,
          ),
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

  final bool tailOnRight;

  const _BubblePainter(this.tailOnRight);

  @override
  void paint(Canvas canvas, Size size) {
    if (tailOnRight) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    const tail = SpeechBubble._tail;
    final middle = size.height * 0.55;
    final box = Path()
      ..addRRect(
        RRect.fromLTRBR(
          tail,
          2,
          size.width - 2,
          size.height - 2,
          const Radius.circular(22),
        ),
      );
    final point = Path()
      ..moveTo(tail + 6, middle - 11)
      ..quadraticBezierTo(tail - 4, middle + 4, 2, middle + 9)
      ..quadraticBezierTo(tail - 2, middle + 12, tail + 6, middle + 9)
      ..close();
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
  bool shouldRepaint(_BubblePainter old) => old.tailOnRight != tailOnRight;
}
