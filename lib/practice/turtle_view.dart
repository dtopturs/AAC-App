import 'dart:math';

import 'package:flutter/material.dart';

/// What the turtle is doing.
enum TurtleMood { resting, happy, thinking, pointing, waving, asleep }

/// The turtle that keeps someone company while practicing. All of its art is in
/// this file, so other art can take its place.
class TurtleView extends StatefulWidget {
  final TurtleMood mood;

  /// Whether its mouth moves, whatever its mood.
  final bool talking;
  final double size;

  /// Whether it looks to the left instead of the right.
  final bool facesLeft;

  /// Whether it may move. It also keeps still if the device asks for that.
  final bool moves;

  const TurtleView({
    super.key,
    this.mood = TurtleMood.resting,
    this.talking = false,
    this.size = 160,
    this.facesLeft = false,
    this.moves = true,
  });

  @override
  State<TurtleView> createState() => _TurtleViewState();
}

class _TurtleViewState extends State<TurtleView>
    with SingleTickerProviderStateMixin {
  static const _loop = Duration(seconds: 12);

  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: _loop,
  );

  void _startOrStop() {
    final moves = widget.moves && !MediaQuery.disableAnimationsOf(context);
    if (moves && !_clock.isAnimating) {
      _clock.repeat();
    } else if (!moves) {
      _clock
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startOrStop();
  }

  @override
  void didUpdateWidget(TurtleView old) {
    super.didUpdateWidget(old);
    _startOrStop();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: Transform.flip(
          flipX: widget.facesLeft,
          child: CustomPaint(
            size: Size.square(widget.size),
            painter: _TurtlePainter(widget.mood, widget.talking, _clock),
          ),
        ),
      ),
    );
  }
}

class _TurtlePainter extends CustomPainter {
  static const _ink = Color(0xFF2A2622);
  static const _skin = Color(0xFFA5CF6E);
  static const _farSkin = Color(0xFF86B254);
  static const _shell = Color(0xFFCB8D4C);
  static const _patch = Color(0xFFAD7038);
  static const _rim = Color(0xFFE9C48A);
  static const _cheek = Color(0xFFF0A08C);
  static const _mouth = Color(0xFF8E3B3B);
  static const _tongue = Color(0xFFEC8C86);
  static const _line = 4.0;

  final TurtleMood mood;
  final bool talking;
  final Animation<double> clock;

  _TurtlePainter(this.mood, this.talking, this.clock) : super(repaint: clock);

  /// Goes from -1 to 1 and back, [times] times in each loop of the clock.
  double _swing(int times, [double shift = 0]) =>
      sin((clock.value * times + shift) * 2 * pi);

  Paint _fill(Color color) => Paint()..color = color;

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 200);
    final hop = mood == TurtleMood.happy ? max(0.0, _swing(10)) * 9 : 0.0;
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(92, 185),
        width: 128 - hop * 2,
        height: 9,
      ),
      _fill(const Color(0x26000000)),
    );
    canvas.translate(0, -hop);

    _limb(canvas, const [Offset(66, 146), Offset(70, 174)], _farSkin);
    _limb(canvas, const [Offset(124, 146), Offset(130, 174)], _farSkin);
    _tail(canvas);
    _limb(canvas, const [Offset(46, 148), Offset(42, 175)], _skin);
    _arm(canvas);
    _body(canvas);
    _headAndNeck(canvas);
    _shellRim(canvas);
    if (mood == TurtleMood.asleep) _sleepSigns(canvas);
    if (mood == TurtleMood.thinking) _thoughtDots(canvas);
  }

  void _limb(Canvas canvas, List<Offset> points, Color color) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    if (points.length == 3) {
      path.quadraticBezierTo(
        points[1].dx,
        points[1].dy,
        points[2].dx,
        points[2].dy,
      );
    } else {
      path.lineTo(points.last.dx, points.last.dy);
    }
    canvas
      ..drawPath(path, _stroke(_ink, 24 + _line))
      ..drawPath(path, _stroke(color, 24 - _line));
  }

  void _tail(Canvas canvas) {
    final path = Path()
      ..moveTo(30, 138)
      ..quadraticBezierTo(12, 146, 6, 158 + _swing(6) * 3)
      ..quadraticBezierTo(24, 162, 36, 152)
      ..close();
    canvas
      ..drawPath(path, _fill(_skin))
      ..drawPath(path, _stroke(_ink, _line));
  }

  void _body(Canvas canvas) {
    final breath = _swing(3) * 1.2;
    final dome = Path()
      ..moveTo(22, 146)
      ..cubicTo(18, 98, 46, 63 - breath, 84, 62 - breath)
      ..cubicTo(122, 62 - breath, 143, 96, 143, 144)
      ..close();
    canvas.drawPath(dome, _fill(_shell));

    // Patches are a little uneven, as if drawn by hand.
    canvas
      ..save()
      ..clipPath(dome);
    for (final points in const [
      [
        Offset(70, 82),
        Offset(97, 80),
        Offset(108, 101),
        Offset(96, 122),
        Offset(68, 123),
        Offset(56, 103),
      ],
      [
        Offset(16, 104),
        Offset(42, 106),
        Offset(54, 128),
        Offset(46, 150),
        Offset(10, 150),
      ],
      [
        Offset(122, 104),
        Offset(150, 98),
        Offset(156, 150),
        Offset(118, 150),
        Offset(110, 127),
      ],
      [Offset(38, 60), Offset(60, 74), Offset(47, 93), Offset(24, 92)],
      [
        Offset(106, 58),
        Offset(134, 74),
        Offset(136, 90),
        Offset(119, 91),
        Offset(107, 72),
      ],
    ]) {
      final patch = Path()..addPolygon(points, true);
      canvas
        ..drawPath(patch, _fill(_patch))
        ..drawPath(patch, _stroke(_patch, 6));
    }
    canvas
      ..restore()
      ..drawPath(dome, _stroke(_ink, _line));
  }

  /// Drawn over the neck, which comes out from under it.
  void _shellRim(Canvas canvas) {
    final rim = Path()
      ..moveTo(20, 146)
      ..quadraticBezierTo(84, 160, 146, 144);
    canvas
      ..drawPath(rim, _stroke(_ink, 18))
      ..drawPath(rim, _stroke(_rim, 18 - 2 * _line));
  }

  void _headAndNeck(Canvas canvas) {
    final (tilt, drop) = switch (mood) {
      TurtleMood.asleep => (0.2, 24 + _swing(3) * 1.5),
      TurtleMood.thinking => (-0.14 + _swing(2) * 0.02, 0.0),
      TurtleMood.happy => (_swing(10, 0.2) * 0.06, 0.0),
      _ when talking => (_swing(8) * 0.035, 0.0),
      _ => (_swing(3) * 0.02, 0.0),
    };
    canvas
      ..save()
      ..translate(132, 136)
      ..rotate(tilt)
      ..translate(-132, -136 + drop);

    final neck = Path()
      ..moveTo(120, 140 - drop)
      ..quadraticBezierTo(131, 116, 128, 78)
      ..lineTo(160, 82)
      ..quadraticBezierTo(158, 122, 146, 142 - drop)
      ..close();
    final skull = Path()
      ..moveTo(116, 62)
      ..cubicTo(115, 36, 133, 24, 153, 25)
      ..cubicTo(176, 26, 189, 42, 191, 61)
      ..cubicTo(193, 80, 178, 93, 155, 94)
      ..cubicTo(131, 95, 117, 83, 116, 62)
      ..close();
    final head = Path.combine(PathOperation.union, neck, skull);
    canvas
      ..drawPath(head, _fill(_skin))
      ..drawPath(head, _stroke(_ink, _line));
    _face(canvas);
    canvas.restore();
  }

  void _face(Canvas canvas) {
    const left = Offset(145, 56);
    const right = Offset(173, 56);
    canvas
      ..drawOval(
        Rect.fromCenter(center: const Offset(133, 71), width: 13, height: 8),
        _fill(_cheek),
      )
      ..drawOval(
        Rect.fromCenter(center: const Offset(182, 70), width: 9, height: 7),
        _fill(_cheek),
      );

    // Two blinks in each loop, not evenly spaced.
    final time = clock.value * 12;
    final blinks = (time > 3 && time < 3.14) || (time > 8.4 && time < 8.54);
    for (final eye in [left, right]) {
      if (mood == TurtleMood.asleep || blinks) {
        canvas.drawPath(
          Path()
            ..moveTo(eye.dx - 6, eye.dy)
            ..quadraticBezierTo(eye.dx, eye.dy + 5, eye.dx + 6, eye.dy),
          _stroke(_ink, 3.6),
        );
      } else if (mood == TurtleMood.happy) {
        canvas.drawPath(
          Path()
            ..moveTo(eye.dx - 6.5, eye.dy + 3)
            ..quadraticBezierTo(eye.dx, eye.dy - 8, eye.dx + 6.5, eye.dy + 3),
          _stroke(_ink, 4),
        );
      } else {
        final look = switch (mood) {
          TurtleMood.thinking => const Offset(1.5, -4),
          TurtleMood.pointing => const Offset(2.5, 1),
          _ => Offset.zero,
        };
        final at = eye + look;
        canvas
          ..drawOval(
            Rect.fromCenter(center: at, width: 10.5, height: 14),
            _fill(_ink),
          )
          ..drawCircle(at + const Offset(1.8, -3.2), 2.2, _fill(Colors.white));
      }
    }
    _drawMouth(canvas);
  }

  void _drawMouth(Canvas canvas) {
    const center = Offset(161, 74);
    final open = switch (mood) {
      TurtleMood.asleep => 0.0,
      _ when talking => 4 + 5 * (0.5 + 0.5 * _swing(34) * _swing(9, 0.1)),
      TurtleMood.happy => 11.0,
      TurtleMood.waving => 8.0,
      _ => 0.0,
    };
    if (open > 0) {
      final (x, y) = (center.dx, center.dy - 1);
      final mouth = Path()
        ..moveTo(x - 10, y)
        ..quadraticBezierTo(x, y + 2.5, x + 10, y)
        ..cubicTo(x + 10, y + open * 1.7, x - 10, y + open * 1.7, x - 10, y)
        ..close();
      canvas
        ..drawPath(mouth, _fill(_mouth))
        ..save()
        ..clipPath(mouth)
        ..drawOval(
          Rect.fromCenter(
            center: center + Offset(0, open * 1.25),
            width: 14,
            height: open,
          ),
          _fill(_tongue),
        )
        ..restore()
        ..drawPath(mouth, _stroke(_ink, 3.2));
      return;
    }
    final line = switch (mood) {
      TurtleMood.thinking =>
        Path()
          ..moveTo(center.dx - 5, center.dy + 2)
          ..quadraticBezierTo(
            center.dx + 3,
            center.dy + 6,
            center.dx + 9,
            center.dy - 1,
          ),
      TurtleMood.asleep =>
        Path()
          ..moveTo(center.dx - 5, center.dy + 2)
          ..quadraticBezierTo(
            center.dx,
            center.dy + 6,
            center.dx + 5,
            center.dy + 2,
          ),
      _ =>
        Path()
          ..moveTo(center.dx - 10, center.dy)
          ..quadraticBezierTo(
            center.dx,
            center.dy + 11,
            center.dx + 10,
            center.dy,
          ),
    };
    canvas.drawPath(line, _stroke(_ink, 3.6));
  }

  /// The near front leg, which is also what it waves and points with. It comes
  /// out from under the shell.
  void _arm(Canvas canvas) {
    const shoulder = Offset(114, 152);
    final points = switch (mood) {
      TurtleMood.waving => [
        shoulder,
        const Offset(168, 172),
        Offset(182 + _swing(18) * 6, 118),
      ],
      TurtleMood.pointing => [
        shoulder,
        const Offset(146, 166),
        Offset(182 + _swing(9) * 3, 142),
      ],
      _ => const [Offset(108, 148), Offset(106, 175)],
    };
    _limb(canvas, points, _skin);
  }

  void _thoughtDots(Canvas canvas) {
    final shown = (clock.value * 12 * 1.2).floor() % 4;
    for (var i = 0; i < 3; i++) {
      if (clock.value > 0 && i >= shown) continue;
      final at = [
        const Offset(112, 32),
        const Offset(98, 22),
        const Offset(80, 15),
      ][i];
      canvas
        ..drawCircle(at, 4.0 + i * 1.6, _fill(Colors.white))
        ..drawCircle(at, 4.0 + i * 1.6, _stroke(_ink, 2.6));
    }
  }

  void _sleepSigns(Canvas canvas) {
    for (final (i, at) in const [Offset(166, 34), Offset(178, 12)].indexed) {
      final width = 9.0 + i * 4;
      final y = at.dy + _swing(3, i * 0.2) * 3;
      canvas.drawPath(
        Path()
          ..moveTo(at.dx, y)
          ..lineTo(at.dx + width, y)
          ..lineTo(at.dx, y + width)
          ..lineTo(at.dx + width, y + width),
        _stroke(_ink, 3.4),
      );
    }
  }

  @override
  bool shouldRepaint(_TurtlePainter old) =>
      old.mood != mood || old.talking != talking;
}
