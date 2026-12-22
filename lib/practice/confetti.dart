import 'dart:math';

import 'package:flutter/material.dart';

/// One soft burst of paper bits when it is first shown, and then nothing.
///
/// It fills the space it gets, and never gets in the way of a tap.
class Confetti extends StatefulWidget {
  /// Whether it may move. It also stays away if the device asks for that.
  final bool moves;

  const Confetti({super.key, this.moves = true});

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..addStatusListener((_) => setState(() {}));

  bool get _mayMove => widget.moves && !MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(Confetti old) {
    super.didUpdateWidget(old);
    _update();
  }

  void _update() {
    if (!_mayMove) {
      // Over for good, so it can't burst out later when nobody expects it.
      _time.value = 1;
    } else if (_time.isDismissed) {
      _time.forward();
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: SizedBox.expand(
          child: _time.isCompleted
              ? null
              : RepaintBoundary(
                  child: CustomPaint(painter: _ConfettiPainter(_time)),
                ),
        ),
      ),
    );
  }
}

/// A bit of paper. Speeds are in heights of the space per second.
typedef _Bit = ({
  Offset speed,
  double drift,
  double angle,
  double turn,
  double size,
  bool round,
  Color color,
});

class _ConfettiPainter extends CustomPainter {
  static const _seconds = 1.8;
  static const _gravity = 1.15;
  static const _colors = [
    Color(0xFFE9695C),
    Color(0xFFF4B942),
    Color(0xFF6DB38A),
    Color(0xFF6FA8D6),
    Color(0xFFF3A7B5),
    Color(0xFFFFF3DC),
  ];

  /// The same every time, so that it holds no surprises.
  static final List<_Bit> _bits = () {
    final random = Random(7);
    double between(double low, double high) =>
        low + random.nextDouble() * (high - low);
    return [
      for (var i = 0; i < 56; i++)
        (
          speed: Offset(
            // Spread evenly to both sides, in a mixed order.
            (i * 0.618) % 1 * 1.8 - 0.9 + between(-0.05, 0.05),
            between(-0.75, -0.05),
          ),
          drift: between(-0.03, 0.03),
          angle: between(0, pi),
          turn: between(-3, 3),
          size: between(0.7, 1.25),
          round: i % 4 == 0,
          color: _colors[i % _colors.length],
        ),
    ];
  }();

  final Animation<double> time;

  _ConfettiPainter(this.time) : super(repaint: time);

  @override
  void paint(Canvas canvas, Size size) {
    if (time.value == 0 || time.value == 1) return;
    final t = time.value * _seconds;
    final start = Offset(size.width / 2, size.height * 0.38);
    // Wide spaces get a wider burst.
    final reach = Size(max(size.height, size.width * 0.75), size.height);
    final unit = (size.shortestSide * 0.034).clamp(4.0, 13.0);
    // The air slows them down sideways.
    final spread = (1 - exp(-2.2 * t)) / 1.6;
    // They get smaller at the very end instead of vanishing all at once.
    final left = ((1 - time.value) / 0.25).clamp(0.0, 1.0);
    canvas.clipRect(Offset.zero & size);
    for (final bit in _bits) {
      final x = bit.speed.dx * spread + bit.drift * sin(t * 4 + bit.angle);
      final y = bit.speed.dy * t + _gravity * t * t / 2;
      final paint = Paint()..color = bit.color;
      final width = unit * bit.size * left;
      canvas
        ..save()
        ..translate(start.dx + x * reach.width, start.dy + y * reach.height)
        ..rotate(bit.angle + bit.turn * t);
      if (bit.round) {
        canvas.drawCircle(Offset.zero, width * 0.45, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: width,
            height: width * 0.6,
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
