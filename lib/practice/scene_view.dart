import 'dart:math';

import 'package:flutter/material.dart';

import '../models/aac_models.dart';
import '../widgets/app_colors.dart';
import '../widgets/localized.dart';
import '../widgets/picture_view.dart';
import 'activities.dart';

/// A place on a day out, with the things that were chosen there.
///
/// It fills the space it gets. The bottom left stays free for the turtle.
class SceneView extends StatelessWidget {
  final Place place;

  /// Up to three. A null leaves its spot empty.
  final List<PictureRef?> items;

  /// Whether new things may pop in. They also just appear if the device asks
  /// for no animations.
  final bool moves;

  const SceneView({
    super.key,
    required this.place,
    this.items = const [],
    this.moves = true,
  });

  @override
  Widget build(BuildContext context) {
    final mayMove = moves && !MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: place.title.on(context),
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final layout = _Layout(place, constraints.biggest);
            return Stack(
              // Going somewhere else starts over, so nothing pops in there.
              key: ValueKey(place),
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(painter: _ScenePainter(layout)),
                ),
                for (final (index, spot) in layout.spots.indexed)
                  Positioned.fromRect(
                    rect: spot,
                    child: AnimatedSwitcher(
                      duration: mayMove
                          ? const Duration(milliseconds: 450)
                          : Duration.zero,
                      reverseDuration: Duration.zero,
                      switchInCurve: Curves.easeOutBack,
                      transitionBuilder: (child, size) =>
                          ScaleTransition(scale: size, child: child),
                      child: switch (items.elementAtOrNull(index)) {
                        null => const SizedBox.expand(),
                        final item => _Card(
                          item,
                          key: ValueKey(item),
                          tilt: const [-0.025, 0.018, -0.012][index],
                        ),
                      },
                    ),
                  ),
                if (place == Place.shop)
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _ScenePainter(layout, inFront: true),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A picture on light paper, as pictures are hard to see on a busy background.
class _Card extends StatelessWidget {
  final PictureRef picture;
  final double tilt;

  const _Card(this.picture, {super.key, required this.tilt});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: tilt,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide;
          return Container(
            padding: EdgeInsets.all(side * 0.07),
            decoration: BoxDecoration(
              color: AppColors.paper,
              borderRadius: BorderRadius.circular(side * 0.14),
              border: Border.all(color: AppColors.line, width: side * 0.025),
            ),
            child: PictureView(picture),
          );
        },
      ),
    );
  }
}

/// Where things go. The drawings use their own units, so that they look the
/// same at every size: a scene is at least 165 wide and 100 high. What stands
/// on the floor is measured from the bottom, and what hangs from the top.
class _Layout {
  final Place place;
  final Size size;

  /// Pixels in one unit.
  late final double unit = max(0.01, min(size.width / 165, size.height / 100));
  late final double w = size.width / unit;
  late final double h = size.height / unit;

  /// How wide a card is.
  late final double card = min(place == Place.movie ? 42 : 38, w * 0.2);

  _Layout(this.place, this.size);

  /// The middle of a card, from left to right.
  double x(int index) => w * (0.445 + 0.21 * index);

  /// The middle of all cards, from top to bottom.
  late final double y = switch (place) {
    Place.cafe || Place.party => h - 27 - card / 2,
    Place.movie => (h - 16) / 2,
    Place.shop => h - 36.5 - card / 2,
    Place.bus => (h - 24) / 2,
    Place.doctor => (h - 34) / 2,
  };

  late final List<Rect> spots = [
    for (var i = 0; i < 3; i++)
      Rect.fromCenter(
        center: Offset(x(i), y) * unit,
        width: card * unit,
        height: card * unit,
      ),
  ];
}

/// Draws the places in flat colors, with shapes that are a little uneven as if
/// they were cut out of paper.
class _ScenePainter extends CustomPainter {
  final _Layout layout;

  /// Only draws what is in front of the cards.
  final bool inFront;

  _ScenePainter(this.layout, {this.inFront = false});

  static const _white = Color(0xFFFFFBF3);
  static const _wood = Color(0xFFB97F50);
  static const _darkWood = Color(0xFF8F5C38);
  static const _red = Color(0xFFD9604F);
  static const _yellow = Color(0xFFF2BC4B);
  static const _green = Color(0xFF7FB08A);
  static const _blue = Color(0xFF6C9DC2);
  static const _pink = Color(0xFFEFA3A9);
  static const _sky = Color(0xFFBFE0EA);

  late Canvas _canvas;
  double get w => layout.w;
  double get h => layout.h;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    _canvas = canvas;
    canvas
      ..save()
      ..scale(layout.unit);
    if (inFront) {
      _trolley();
    } else {
      switch (layout.place) {
        case Place.cafe:
          _cafe();
        case Place.movie:
          _movie();
        case Place.shop:
          _shop();
        case Place.bus:
          _bus();
        case Place.doctor:
          _doctor();
        case Place.party:
          _party();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.layout.size != layout.size || old.layout.place != layout.place;

  /// A box with round corners that aren't quite straight.
  void _box(
    double left,
    double top,
    double width,
    double height,
    Color color, {
    double round = 2,
  }) {
    final random = Random((left * 7 + top * 13 + width * 3).round());
    final uneven = min(1.0, min(width, height) * 0.05);
    double off() => (random.nextDouble() - 0.5) * 2 * uneven;
    _shape(
      [
        Offset(left + off(), top + off()),
        Offset(left + width + off(), top + off()),
        Offset(left + width + off(), top + height + off()),
        Offset(left + off(), top + height + off()),
      ],
      color,
      round: round,
    );
  }

  /// A closed shape with rounded corners.
  void _shape(List<Offset> points, Color color, {double round = 0}) {
    final path = Path();
    for (final (i, corner) in points.indexed) {
      Offset toward(Offset other) {
        final way = other - corner;
        return corner + way * min(0.5, round / max(0.01, way.distance));
      }

      final from = toward(points[(i - 1) % points.length]);
      final to = toward(points[(i + 1) % points.length]);
      i == 0 ? path.moveTo(from.dx, from.dy) : path.lineTo(from.dx, from.dy);
      path.quadraticBezierTo(corner.dx, corner.dy, to.dx, to.dy);
    }
    _canvas.drawPath(path..close(), Paint()..color = color);
  }

  void _oval(double x, double y, double width, double height, Color color) =>
      _canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: width, height: height),
        Paint()..color = color,
      );

  /// A line that bends to one side by [bend].
  void _line(
    double x1,
    double y1,
    double x2,
    double y2,
    Color color, {
    double thick = 1,
    double bend = 0,
  }) {
    final way = Offset(x2 - x1, y2 - y1);
    final side = way.distance == 0
        ? Offset.zero
        : Offset(-way.dy, way.dx) / way.distance;
    final middle = Offset((x1 + x2) / 2, (y1 + y2) / 2) + side * bend * 2;
    _canvas.drawPath(
      Path()
        ..moveTo(x1, y1)
        ..quadraticBezierTo(middle.dx, middle.dy, x2, y2),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = thick,
    );
  }

  /// The wall and the floor.
  void _room(Color wall, Color floor, double floorHeight) {
    _canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = wall);
    _canvas.drawRect(
      Rect.fromLTWH(0, h - floorHeight, w, floorHeight),
      Paint()..color = floor,
    );
  }

  void _tree(double x, double bottom, double height, Color color) {
    _line(x, bottom, x, bottom - height * 0.5, _darkWood, thick: height * 0.1);
    _oval(x, bottom - height * 0.62, height * 0.62, height * 0.72, color);
    _oval(
      x + height * 0.2,
      bottom - height * 0.48,
      height * 0.45,
      height * 0.42,
      color,
    );
  }

  void _cup(double x, double bottom, Color color) {
    _line(
      x + 3,
      bottom - 5.5,
      x + 3.2,
      bottom - 2,
      color,
      thick: 1.3,
      bend: -1.6,
    );
    _shape(
      [
        Offset(x - 4, bottom - 7),
        Offset(x + 4, bottom - 7),
        Offset(x + 3, bottom),
        Offset(x - 3, bottom),
      ],
      color,
      round: 1.6,
    );
  }

  void _cafe() {
    _room(const Color(0xFFF6E2C3), const Color(0xFFD9AE7E), 16);

    // The window, with the street outside.
    final width = w * 0.24;
    _box(5, 9, width + 6, 47, _white, round: 3);
    _canvas
      ..save()
      ..clipRect(Rect.fromLTWH(8, 12, width, 41));
    _canvas.drawRect(Rect.fromLTWH(8, 12, width, 41), Paint()..color = _sky);
    _box(8 + width * 0.52, 24, width * 0.4, 34, const Color(0xFFE3A587));
    for (final y in [29.0, 38.0]) {
      _box(12 + width * 0.52, y, 4, 5, _white, round: 0.5);
      _box(12 + width * 0.7, y, 4, 5, _white, round: 0.5);
    }
    _tree(8 + width * 0.27, 54, 32, _green);
    _canvas.restore();
    _line(8 + width / 2, 11, 8 + width / 2, 54, _white, thick: 2);
    _box(3, 54, width + 10, 4, _wood, round: 1.5);

    // Cups on a shelf.
    final left = w * 0.42;
    _box(left, 25, w * 0.53, 3, _wood, round: 1);
    final cups = ((w * 0.53 - 24) / 13).floor();
    for (var i = 0; i < cups; i++) {
      _cup(left + 8 + i * 13, 25, const [_red, _white, _blue, _white][i % 4]);
    }
    final jar = left + w * 0.53 - 9;
    _box(jar - 5, 11, 10, 14, _white);
    _box(jar - 5, 16, 10, 9, _darkWood);
    _box(jar - 5.5, 9.5, 11, 3, _red, round: 1);

    // The lamp.
    final lamp = w * 0.345;
    _line(lamp, 0, lamp, 13, _darkWood, thick: 0.9);
    _oval(lamp, 23, 7, 7, const Color(0xFFFFEDB0));
    _shape(
      [
        Offset(lamp - 4, 12),
        Offset(lamp + 4, 12),
        Offset(lamp + 10, 23),
        Offset(lamp - 10, 23),
      ],
      _red,
      round: 2,
    );

    _table(_wood, _darkWood);
    for (var i = 0; i < 3; i++) {
      _oval(layout.x(i), h - 25, 29, 5, _white);
    }
  }

  /// The cards stand on it.
  void _table(Color top, Color legs) {
    final left = w * 0.33;
    _box(left + 8, h - 24, 5, 30, legs);
    _box(w * 0.98 - 13, h - 24, 5, 30, legs);
    _box(left, h - 28, w * 0.65, 7, top, round: 3);
  }

  void _movie() {
    _room(const Color(0xFF54435C), const Color(0xFF413348), 14);
    final left = w * 0.31, right = w * 0.99;
    _box(left - 3, 7, right - left + 3, h - 30, const Color(0xFF332739));
    _box(left, 10, right - left - 3, h - 36, _white, round: 2);

    // Curtains, with a fold here and there.
    const cloth = Color(0xFFC94F4A), fold = Color(0xFFA93E3E);
    void curtain(double from, double to) {
      _box(from, -4, to - from, h - 14, cloth, round: 4);
      for (var x = from + 7; x < to - 3; x += 10) {
        _line(x, 8, x + 0.6, h - 24, fold, thick: 1.6, bend: 0.5);
      }
    }

    curtain(-4, w * 0.295);
    curtain(w * 0.972, w + 6);
    final scallops = (w / 21).round();
    final step = w / scallops;
    for (var i = 0; i < scallops; i++) {
      _oval(
        step * (i + 0.5),
        2,
        step + 1.5,
        i.isEven ? 18 : 17,
        i.isEven ? fold : const Color(0xFFB94643),
      );
    }

    // Two rows of seats, seen from behind.
    void seats(double top, double width, double shift, Color color) {
      for (var x = shift; x < w; x += width + 3) {
        _box(x, top, width, 40, color, round: 6);
      }
    }

    seats(h - 19, 23, -9, const Color(0xFF7A3D48));
    seats(h - 10, 27, 4, const Color(0xFF9A4A50));
  }

  void _shop() {
    _room(const Color(0xFFF4E6CF), const Color(0xFFD8C3A5), 15);
    // A rack of shelves over the whole wall.
    final bottom = h - 13;
    _box(3, 5, w - 6, bottom - 5, const Color(0xFFE2C49B), round: 2);
    final rows = max(2, ((bottom - 8) / 27).floor());
    final rowHeight = (bottom - 8) / rows;
    for (var row = 0; row < rows; row++) {
      final shelf = 8 + rowHeight * (row + 1);
      var x = 8.0;
      for (var i = row * 3; x < w - 26; i++) {
        x += _goods(i, x, shelf - 2) + 3.5;
      }
      _box(3, shelf - 2, w - 6, 3.4, _wood, round: 1);
    }
    _box(2, 3, 3.5, bottom, _darkWood, round: 1);
    _box(w - 5.5, 3, 3.5, bottom, _darkWood, round: 1);
  }

  /// Something to buy, standing on a shelf. Returns how wide it is.
  double _goods(int kind, double x, double bottom) {
    final color = const [_red, _blue, _yellow, _green, _pink][kind % 5];
    switch (kind % 6) {
      case 0: // A box with a label.
        _box(x, bottom - 17, 12, 17, color);
        _box(x + 2.5, bottom - 12, 7, 6, _white, round: 1);
        return 12;
      case 1: // Folded clothes.
        for (var i = 0; i < 3; i++) {
          _box(
            x + i % 2,
            bottom - 4.2 * (i + 1),
            16,
            4,
            [color, _white, _pink][i],
            round: 1.8,
          );
        }
        return 17;
      case 2: // A bottle.
        _box(x + 2.3, bottom - 18, 3.4, 8, color, round: 1);
        _box(x, bottom - 12.5, 8, 12.5, color);
        _box(x, bottom - 8.5, 8, 4, _white, round: 0.3);
        return 8;
      case 3: // Books.
        for (var i = 0; i < 3; i++) {
          final height = [16.0, 13.5, 15.0][i];
          _box(
            x + i * 4.3,
            bottom - height,
            4,
            height,
            [_blue, _yellow, color][i],
            round: 0.8,
          );
        }
        return 13;
      case 4: // A hat.
        _box(x + 4, bottom - 9.5, 10, 9, color, round: 4);
        _box(x + 3.8, bottom - 4.6, 10.4, 2.2, _white, round: 0.4);
        _box(x, bottom - 2.6, 18, 2.6, color, round: 1.3);
        return 18;
      default: // A jar.
        _box(x, bottom - 12, 10, 12, _white, round: 2.5);
        _box(x + 0.3, bottom - 8, 9.4, 7.5, color, round: 2.5);
        _box(x + 0.8, bottom - 14, 8.4, 3, _darkWood, round: 1);
        return 10;
    }
  }

  /// The cards stick out of it.
  void _trolley() {
    const metal = Color(0xFF6B7C86);
    final left = w * 0.345, right = w * 0.965;
    final top = h - 37, bottom = h - 15;
    _shape(
      [
        Offset(left, top),
        Offset(right, top),
        Offset(right - 7, bottom),
        Offset(left + 7, bottom),
      ],
      const Color(0xFFE2E9E8),
      round: 3,
    );
    for (final y in [top + 8, top + 14.5]) {
      final inset = (y - top) * 0.32;
      _line(left + inset, y, right - inset, y, metal);
    }
    final bars = ((right - left) / 11).round();
    for (var i = 1; i < bars; i++) {
      final part = i / bars;
      _line(
        left + (right - left) * part,
        top,
        left + 7 + (right - left - 14) * part,
        bottom,
        metal,
      );
    }
    _line(left, top, right, top, _red, thick: 3);
    _line(left, top, left - 5, top - 6, _red, thick: 3);
    _line(left + 7, bottom, right - 7, bottom, metal, thick: 2);
    for (final x in [left + 16, right - 16]) {
      _line(x, bottom, x, h - 7, metal, thick: 2);
      _oval(x, h - 6.5, 8, 8, const Color(0xFF4A4247));
      _oval(x, h - 6.5, 3, 3, _white);
    }
  }

  void _bus() {
    _room(const Color(0xFFEFE3CC), const Color(0xFF8E98A0), 9);
    _canvas.drawRect(
      Rect.fromLTWH(0, h - 30, w, 22),
      Paint()..color = const Color(0xFFDCC9A6),
    );

    // One window for every card, and one over the turtle.
    final width = w * 0.182;
    final top = 13.0, height = h - 24 - 20;
    final windows = [
      layout.x(0) - w * 0.21 - w * 0.03,
      for (var i = 0; i < 3; i++) layout.x(i),
    ];
    _canvas.save();
    final glass = Path();
    for (final (i, x) in windows.indexed) {
      final wide = i == 0 ? w * 0.25 : width;
      final middle = i == 0 ? w * 0.175 : x;
      _box(
        middle - wide / 2 - 2,
        top - 2,
        wide + 4,
        height + 4,
        const Color(0xFF5E6B75),
        round: 6,
      );
      glass.addRRect(
        RRect.fromLTRBR(
          middle - wide / 2,
          top,
          middle + wide / 2,
          top + height,
          const Radius.circular(5),
        ),
      );
    }
    _canvas.clipPath(glass);
    _canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = _sky);
    final ground = top + height;
    _oval(w * 0.15, ground + 8, w * 0.75, 40, const Color(0xFFA9CB9B));
    _oval(w * 0.72, ground + 10, w * 1.1, 50, const Color(0xFFA9CB9B));
    _oval(w * 0.1, top + 10, 17, 6, _white);
    _oval(w * 0.13, top + 7.5, 11, 7, _white);
    _box(w * 0.2, ground - 24, 14, 30, const Color(0xFFE3A587));
    _box(w * 0.2 + 3, ground - 20, 3, 4, _white, round: 0.4);
    _box(w * 0.2 + 8, ground - 20, 3, 4, _white, round: 0.4);
    for (final x in [0.09, 0.37, 0.55, 0.73, 0.94]) {
      _tree(w * x, ground + 1, 24, _green);
    }
    _canvas.restore();

    // The rail, with loops to hold on to.
    _line(-2, 5, w + 2, 5, _yellow, thick: 2.4);
    for (final x in [0.175, 0.55, 0.76]) {
      _line(w * x, 5, w * x, 12, const Color(0xFF6B5A50), thick: 1.6);
      _canvas.drawCircle(
        Offset(w * x, 15.5),
        3.4,
        Paint()
          ..color = _white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7,
      );
    }

    // The seats, seen from behind.
    final step = w * 0.21;
    for (var i = -2; i < 3; i++) {
      final x = layout.x(0) + step * i;
      final seat = step - 5;
      _box(
        x - seat * 0.28,
        h - 27,
        seat * 0.56,
        12,
        const Color(0xFF3F6E93),
        round: 4,
      );
      _box(x - seat / 2, h - 21, seat, 30, const Color(0xFF4C80A8), round: 6);
      _box(x - seat / 2 + 4, h - 14, seat - 8, 30, _blue, round: 4);
    }
    _line(w * 0.315, 5, w * 0.315, h, _yellow, thick: 2.6);
  }

  void _doctor() {
    _room(const Color(0xFFD6E8E6), const Color(0xFFB9CBC9), 11);
    _line(0, h - 11, w, h - 11, _white, thick: 2);

    // The chart for testing eyes.
    final x = w * 0.17;
    _box(x - 15, 7, 30, 42, _white);
    _line(x - 16, 7, x + 16, 7, _darkWood, thick: 2.4);
    const ink = Color(0xFF4A4247);
    var top = 12.0;
    for (final (count, size) in [(1, 9.0), (2, 6.5), (3, 4.8), (5, 3.2)]) {
      for (var i = 0; i < count; i++) {
        final left = x + (i - count / 2) * size * 1.45 + size * 0.22;
        _letterE(left, top, size, ink, i);
      }
      top += size + 3;
    }

    // The board the cards are pinned to.
    final left = layout.x(0) - layout.card / 2 - 5;
    final right = layout.x(2) + layout.card / 2 + 5;
    final up = layout.y - layout.card / 2 - 4;
    _box(left, up, right - left, layout.card + 8, _wood, round: 3);
    _box(
      left + 2,
      up + 2,
      right - left - 4,
      layout.card + 4,
      const Color(0xFFEBD3AE),
    );

    // The bed, with its pillow and a sheet of paper.
    final start = w * 0.36, end = w * 0.96;
    for (final leg in [start + 9, end - 13]) {
      _box(leg, h - 16, 4, 13, const Color(0xFF7E8F96), round: 1);
    }
    _box(start + 5, h - 17, end - start - 10, 5, const Color(0xFF9FB0B5));
    _box(start, h - 25, end - start, 10, const Color(0xFF5F9EA0), round: 4);
    _box(start + 26, h - 26, end - start - 40, 4, _white, round: 1);
    _box(start + 32, h - 25, 20, 13, _white, round: 1);
    _box(start + 2, h - 31, 25, 8, const Color(0xFFF7E3B5), round: 4);
  }

  /// The letter E, turned a different way each time.
  void _letterE(double left, double top, double size, Color color, int turn) {
    _canvas
      ..save()
      ..translate(left + size / 2, top + size / 2)
      ..rotate(turn * pi / 2);
    final paint = Paint()..color = color;
    final half = size / 2, bar = size / 5;
    _canvas.drawRect(Rect.fromLTWH(-half, -half, bar, size), paint);
    for (var i = 0; i < 3; i++) {
      _canvas.drawRect(
        Rect.fromLTWH(-half, -half + i * bar * 2, size, bar),
        paint,
      );
    }
    _canvas.restore();
  }

  void _party() {
    _room(const Color(0xFFFBE3CF), const Color(0xFFDDB08C), 14);
    // Paper dots on the wall.
    final random = Random(4);
    for (var i = 0; i < 26; i++) {
      final size = 1.6 + random.nextDouble() * 1.4;
      _oval(
        w * (i + random.nextDouble()) / 26,
        20 + random.nextDouble() * (h - 45),
        size,
        size,
        const [_yellow, _pink, _white, _green][i % 4],
      );
    }

    // Bunting on two strings.
    void flags(double from, double to, double sag, int shift) {
      const string = Color(0xFF9A6B4F);
      _line(from, 3, to, 3, string, bend: sag);
      final count = ((to - from) / 15).round();
      for (var i = 0; i < count; i++) {
        final t = (i + 0.5) / count;
        final x = from + (to - from) * t;
        final y = 3 + sag * 4 * t * (1 - t);
        final lean = sag * (0.5 - t) * 0.4;
        _shape(
          [
            Offset(x - 5.4, y - lean * 0.4),
            Offset(x + 5.4, y + lean * 0.4),
            Offset(x - lean * 0.6, y + 12.5),
          ],
          const [_red, _yellow, _blue, _white, _green][(i + shift) % 5],
          round: 0.8,
        );
      }
    }

    flags(-3, w * 0.47, 8, 0);
    flags(w * 0.47, w + 3, 9, 3);

    _balloon(w * 0.055, 39, _blue, w * 0.13, h - 20);
    _balloon(w * 0.21, 37, _yellow, w * 0.14, h - 20);
    _balloon(w * 0.13, 32, _red, w * 0.135, h - 20);

    // The table, with a cloth.
    _table(_white, _darkWood);
    final left = w * 0.33, width = w * 0.65;
    final folds = (width / 13).round();
    final step = width / folds;
    for (var i = 0; i < folds; i++) {
      _oval(left + step * (i + 0.5), h - 15, step + 0.6, 11, _pink);
    }
    _box(left, h - 25, width, 10, _pink, round: 1);
    _box(left - 1, h - 28, width + 2, 4.5, _white, round: 2);
    for (var i = 0; i < 3; i++) {
      _oval(layout.x(i), h - 26.5, 29, 4, const [_yellow, _blue, _yellow][i]);
    }
  }

  void _balloon(double x, double y, Color color, double endX, double endY) {
    _line(x, y + 12, endX, endY, const Color(0xFF9A6B4F), thick: 0.7, bend: 2);
    _shape(
      [Offset(x, y + 10), Offset(x + 2.4, y + 14.5), Offset(x - 2.4, y + 14.5)],
      color,
      round: 0.6,
    );
    _shape(
      [
        Offset(x - 9.5, y - 13),
        Offset(x + 9.5, y - 13),
        Offset(x + 10.5, y + 4),
        Offset(x, y + 15),
        Offset(x - 10.5, y + 4),
      ],
      color,
      round: 11,
    );
    _line(x - 5.6, y - 2, x - 3.4, y - 7, _white, thick: 1.6, bend: 0.6);
  }
}
