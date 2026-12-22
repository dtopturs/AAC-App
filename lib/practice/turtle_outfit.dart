import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';

import 'practice_rewards.dart';

const _file = 'assets/turtle/turtle.json';

/// Enough for a full wardrobe on screen, without keeping every outfit ever.
const _mostKept = 24;

final _ready = <String, LottieComposition>{};
final _loading = <String, Future<LottieComposition>>{};

String _key(Set<TurtleItem> worn) =>
    ([for (final item in worn) item.index]..sort()).join(',');

/// The turtle in these clothes, if it was loaded before. Showing it right away
/// avoids an empty moment.
LottieComposition? loadedTurtle(Set<TurtleItem> worn) => _ready[_key(worn)];

/// Loads the turtle in these clothes, or as the artists made it without any.
Future<LottieComposition> loadTurtle(Set<TurtleItem> worn) {
  final key = _key(worn);
  final ready = _ready.remove(key);
  if (ready != null) {
    // Back in as the newest one.
    _ready[key] = ready;
    return SynchronousFuture(ready);
  }
  return _loading[key] ??= () async {
    try {
      final turtle = worn.isEmpty
          ? await AssetLottie(_file).load()
          : await LottieComposition.fromBytes(
              utf8.encode(
                jsonEncode(
                  dressTurtle(
                    jsonDecode(await rootBundle.loadString(_file))
                        as Map<String, dynamic>,
                    worn,
                  ),
                ),
              ),
            );
      _ready[key] = turtle;
      if (_ready.length > _mostKept) _ready.remove(_ready.keys.first);
      return turtle;
    } finally {
      // Not kept after an error, so that it can be tried again.
      _loading.remove(key);
    }
  }();
}

/// Layers of the artists' file, by their number.
const _eyes = 6, _mouth = 8, _head = 9, _shell = 13, _shellShape = 11;
const _shellLines = 12;

/// Where the layers are while the turtle rests. Clothes are drawn for that
/// pose, in the 1024 by 1024 picture.
const _headAt = (-8.53, 382.687);
const _shellAt = (155.47, 199.141);

/// The point of the head's outline that hats sit on.
const _topOfHead = 7;

/// Adds clothes to the turtle's animation and leaves [animation] as it was.
///
/// Every piece hangs on a layer the artists animated, so it moves exactly like
/// the turtle does.
Map<String, dynamic> dressTurtle(
  Map<String, dynamic> animation,
  Set<TurtleItem> worn,
) {
  final spots = {for (final item in worn) item.spot: item};
  if (spots.isEmpty) return animation;
  return {
    ...animation,
    'assets': [
      for (final asset in animation['assets'] as List<dynamic>)
        if (asset case {'id': 'comp_0', 'layers': final List<dynamic> layers})
          {...asset as Map<String, dynamic>, 'layers': _dressed(layers, spots)}
        else
          asset,
    ],
  };
}

/// Earlier layers are drawn on top of later ones.
List<dynamic> _dressed(
  List<dynamic> layers,
  Map<TurtleSpot, TurtleItem> spots,
) {
  Map<String, dynamic> layer(int number) =>
      layers.firstWhere((layer) => layer['ind'] == number)
          as Map<String, dynamic>;

  // New numbers, far from the artists' own.
  var number = 100;
  Map<String, dynamic> clothes(
    TurtleItem item, {
    required int on,
    required Map<String, dynamic> position,
    List<_Shape>? shapes,
    bool cutOut = false,
  }) => {
    'ddd': 0,
    'ind': number++,
    'ty': 4,
    'nm': item.name,
    'parent': on,
    'sr': 1,
    if (cutOut) 'tt': 1,
    'ks': {
      'o': _still(100),
      'r': _still(0),
      'p': position,
      'a': _still([0, 0, 0]),
      's': _still([100, 100, 100]),
    },
    'ao': 0,
    // Within a layer, too, the first shape is on top.
    'shapes': [
      for (final shape in (shapes ?? _drawings[item]!).reversed) shape.toJson(),
    ],
    'ip': 0,
    'op': 166,
    'st': 0,
    'bm': 0,
  };

  final hat = spots[TurtleSpot.hat];
  final glasses = spots[TurtleSpot.glasses];
  final neck = spots[TurtleSpot.neck];
  final shell = spots[TurtleSpot.shell];
  return [
    if (hat != null)
      clothes(hat, on: _head, position: _withOutline(layer(_head))),
    if (glasses != null) ...[
      clothes(glasses, on: _eyes, position: _still([0, 0, 0])),
      {...layer(_head), 'ind': number++, 'td': 1},
      clothes(
        glasses,
        on: _eyes,
        position: _still([0, 0, 0]),
        shapes: [_glassesArms[glasses]!],
        cutOut: true,
      ),
    ],
    for (final old in layers) ...[
      old,
      if (old['ind'] == _mouth && neck != null)
        clothes(neck, on: _head, position: _withOutline(layer(_head))),
      // Below the lines of the shell, and cut out along its edge.
      if (old['ind'] == _shellLines && shell != null) ...[
        {...layer(_shellShape), 'ind': number++},
        clothes(
          shell,
          on: _shell,
          position: _still([-_shellAt.$1, -_shellAt.$2, 0]),
          cutOut: true,
        ),
      ],
    ],
  ];
}

/// The head also changes its shape when it looks around. This follows its
/// outline with the same timing.
Map<String, dynamic> _withOutline(Map<String, dynamic> head) {
  final frames = head['shapes'][0]['it'][0]['ks']['k'] as List<dynamic>;
  List<dynamic> top(dynamic frame) =>
      frame['s'][0]['v'][_topOfHead] as List<dynamic>;
  final rest = top(frames.last);
  return {
    'a': 1,
    'k': [
      for (final frame in frames)
        {
          't': frame['t'],
          if (frame['i'] != null) 'i': frame['i'],
          if (frame['o'] != null) 'o': frame['o'],
          's': [
            (top(frame)[0] as num) - (rest[0] as num) - _headAt.$1,
            (top(frame)[1] as num) - (rest[1] as num) - _headAt.$2,
            0,
          ],
        },
    ],
  };
}

Map<String, dynamic> _still(Object value) => {'a': 0, 'k': value};

/// One flat shape: filled, or a line if it has a [width].
class _Shape {
  /// M, L, C and Z as in SVG, with a space between all parts.
  final String path;
  final int color;
  final double? width;

  const _Shape(this.path, this.color, [this.width]);

  Map<String, dynamic> toJson() => {
    'ty': 'gr',
    'it': [
      for (final outline in _outlines(path))
        {'ty': 'sh', 'ks': _still(outline)},
      {
        'ty': width == null ? 'fl' : 'st',
        'c': _still([
          for (final shift in const [16, 8, 0]) (color >> shift & 0xFF) / 255,
          1,
        ]),
        'o': _still(100),
        if (width == null) 'r': 1,
        if (width != null) ...{'w': _still(width!), 'lc': 2, 'lj': 2},
      },
      {
        'ty': 'tr',
        'p': _still([0, 0]),
        'a': _still([0, 0]),
        's': _still([100, 100]),
        'r': _still(0),
        'o': _still(100),
      },
    ],
  };
}

/// Lottie keeps the handles of a curve next to its points, relative to them.
List<Map<String, dynamic>> _outlines(String path) {
  final parts = path.split(' ');
  final outlines = <Map<String, dynamic>>[];
  var points = <List<double>>[],
      ins = <List<double>>[],
      outs = <List<double>>[];
  var at = 0;
  List<double> next() => [double.parse(parts[at++]), double.parse(parts[at++])];
  List<double> from(List<double> point, List<double> handle) => [
    handle[0] - point[0],
    handle[1] - point[1],
  ];
  void add(List<double> point, [List<double>? handle]) {
    points.add(point);
    ins.add(handle == null ? [0, 0] : from(point, handle));
    outs.add([0, 0]);
  }

  while (at < parts.length) {
    switch (parts[at++]) {
      case 'M':
        points = [];
        ins = [];
        outs = [];
        outlines.add({'i': ins, 'o': outs, 'v': points, 'c': false});
        add(next());
      case 'L':
        add(next());
      case 'C':
        outs.last = from(points.last, next());
        final handle = next();
        add(next(), handle);
      case 'Z':
        outlines.last['c'] = true;
    }
  }
  return outlines;
}

/// A slightly uneven circle, like one drawn by hand.
String _dot(double x, double y, double radius) {
  final r = radius, k = radius * 0.56;
  return 'M ${x - r} $y '
      'C ${x - r} ${y - k * 1.08} ${x - k} ${y - r} ${x + r * 0.03} ${y - r} '
      'C ${x + k * 1.05} ${y - r} ${x + r} ${y - k} ${x + r} ${y + r * 0.04} '
      'C ${x + r} ${y + k * 1.05} ${x + k} ${y + r * 0.97} $x ${y + r * 0.97} '
      'C ${x - k * 1.05} ${y + r * 0.97} ${x - r} ${y + k} ${x - r} $y Z';
}

/// Moves and resizes a path that was drawn around 0, 0.
String _place(String path, double x, double y, double scale) {
  var isX = false;
  return [
    for (final part in path.split(' '))
      if (double.tryParse(part) case final number?)
        '${number * scale + ((isX = !isX) ? x : y)}'
      else
        part,
  ].join(' ');
}

const _coral = 0xE5533D, _deepCoral = 0xBF3B2B;
const _cream = 0xFFF1D6, _yellow = 0xFCC21B, _straw = 0xF0C869;
const _blue = 0x3E8FC4, _deepBlue = 0x2B6C99;
const _purple = 0x8A5AA8, _pink = 0xF59BB0, _ink = 0x2A2B28;

const _star =
    'M 2 -52 C 8 -52 15 -24 21 -18 C 28 -13 54 -17 55 -11 '
    'C 56 -4 31 9 28 17 C 26 24 39 45 33 49 C 27 53 9 34 1 34 '
    'C -8 34 -27 52 -33 47 C -38 42 -25 23 -27 15 '
    'C -30 7 -55 -7 -53 -14 C -51 -20 -25 -13 -18 -19 C -12 -24 -5 -52 2 -52 Z';
const _heart =
    'M 1 50 C -18 36 -52 12 -52 -16 C -52 -36 -38 -48 -23 -47 '
    'C -11 -46 -3 -38 0 -28 C 5 -40 14 -48 27 -47 C 43 -46 54 -33 52 -14 '
    'C 49 13 19 37 1 50 Z';

/// Where a pattern fits between the lines of the shell, and how large.
const _plates = [
  (556.0, 262.0, 0.88),
  (498.0, 482.0, 1.0),
  (708.0, 474.0, 1.38),
  (826.0, 352.0, 0.5),
  (368.0, 392.0, 0.45),
];

List<_Shape> _flower(double x, double y, double scale, int petals) => [
  for (final (dx, dy, radius) in const [
    (0.0, -31.0, 22.0),
    (30.0, -9.0, 21.0),
    (18.0, 26.0, 22.0),
    (-19.0, 25.0, 21.0),
    (-30.0, -10.0, 22.0),
  ])
    _Shape(_dot(x + dx * scale, y + dy * scale, radius * scale), petals),
  _Shape(_dot(x, y, 16 * scale), petals == _yellow ? _coral : _yellow),
];

/// The side of the glasses. It ends where the head does, however far the
/// turtle looks around.
const _glassesArms = {
  TurtleItem.sunglasses: _Shape(
    'M 346 500 C 400 494 440 504 490 526',
    _coral,
    20,
  ),
  TurtleItem.roundGlasses: _Shape(
    'M 354 514 C 400 506 440 512 490 530',
    _deepBlue,
    14,
  ),
};

/// Every item from back to front.
final Map<TurtleItem, List<_Shape>> _drawings = {
  TurtleItem.sunHat: [
    const _Shape(
      'M 24 420 C 24 386 130 360 242 360 C 356 360 456 388 458 424 '
      'C 458 458 352 456 240 454 C 126 454 24 456 24 420 Z',
      _straw,
    ),
    const _Shape(
      'M 126 412 C 120 306 150 238 240 236 C 332 236 362 308 358 414 '
      'C 300 434 184 434 126 412 Z',
      _straw,
    ),
    const _Shape(
      'M 125 360 C 190 380 296 381 357 362 L 358 414 '
      'C 300 434 184 434 126 412 Z',
      _coral,
    ),
  ],
  TurtleItem.beanie: [
    _Shape(_dot(248, 246, 44), _cream),
    const _Shape(
      'M 96 430 C 96 316 158 270 246 270 C 336 270 396 320 398 434 Z',
      _blue,
    ),
    const _Shape(
      'M 84 420 C 82 398 92 388 114 384 C 196 370 300 370 382 388 '
      'C 402 392 412 404 410 426 C 408 452 398 460 378 456 '
      'C 296 440 200 440 118 454 C 96 458 86 446 84 420 Z',
      _cream,
    ),
    const _Shape(
      'M 144 398 L 146 430 M 194 392 L 195 424 M 246 390 L 246 422 '
      'M 298 392 L 297 424 M 348 398 L 346 430',
      0xE3CFA8,
      9,
    ),
  ],
  TurtleItem.cap: [
    const _Shape(
      'M 112 436 C 108 326 168 268 254 268 C 344 268 398 330 394 446 '
      'C 304 424 200 422 112 436 Z',
      _coral,
    ),
    const _Shape(
      'M 109 438 C 105 338 152 275 232 266 C 204 312 196 366 200 426 Z',
      _cream,
    ),
    _Shape(_dot(253, 268, 15), _deepCoral),
    const _Shape(
      'M 262 416 C 190 390 74 394 30 430 C 8 450 20 470 48 462 '
      'C 116 446 200 444 262 446 C 280 446 280 422 262 416 Z',
      _deepCoral,
    ),
  ],
  TurtleItem.partyHat: [
    const _Shape(
      'M 140 412 L 246 185 C 250 176 262 176 266 185 L 350 408 '
      'C 290 440 196 442 140 412 Z',
      _purple,
    ),
    const _Shape('M 153 385 L 178 330 L 304.5 287.5 L 325 341 Z', _yellow),
    const _Shape(
      'M 199.5 285 L 222.5 235 L 272.5 203 L 289.5 247.5 Z',
      _yellow,
    ),
    _Shape(_dot(256, 180, 34), _coral),
  ],
  TurtleItem.sunglasses: [
    const _Shape(
      'M 66 474 C 100 458 186 460 206 472 C 214 476 226 476 234 472 '
      'C 258 460 346 462 368 478 C 376 530 350 590 294 590 '
      'C 254 590 236 562 226 527 C 222 515 214 515 210 527 '
      'C 200 562 178 588 140 588 C 88 588 62 530 66 474 Z',
      _coral,
    ),
    const _Shape(
      'M 86 490 C 112 480 168 480 192 490 C 194 532 172 569 140 569 '
      'C 106 569 86 534 86 490 Z',
      _ink,
    ),
    const _Shape(
      'M 246 490 C 270 480 326 482 348 492 C 350 534 328 571 294 571 '
      'C 262 571 244 534 246 490 Z',
      _ink,
    ),
  ],
  TurtleItem.roundGlasses: [
    const _Shape('M 203 520 C 210 510 226 510 234 520', _deepBlue, 14),
    _Shape(_dot(145, 526, 59), _deepBlue, 14),
    _Shape(_dot(294, 529, 60), _deepBlue, 14),
  ],
  TurtleItem.redScarf: [
    const _Shape(
      'M 300 780 C 322 768 352 764 372 776 C 380 820 394 868 398 914 '
      'C 372 926 340 926 314 918 C 312 870 308 824 300 780 Z',
      _deepCoral,
    ),
    const _Shape(
      'M 312 872 C 340 880 368 879 394 872 L 397 894 '
      'C 370 902 342 902 313 895 Z',
      _cream,
    ),
    const _Shape(
      'M 66 664 C 100 730 180 756 262 752 C 350 748 420 706 456 634 '
      'C 470 622 494 646 494 676 C 488 760 370 826 258 826 '
      'C 166 826 92 788 62 728 C 48 700 52 672 66 664 Z',
      _coral,
    ),
    const _Shape(
      'M 286 756 C 300 738 366 726 382 742 C 396 762 390 806 374 816 '
      'C 352 826 312 828 298 816 C 284 802 278 772 286 756 Z',
      _coral,
    ),
    const _Shape('M 292 770 C 300 790 300 802 296 812', _deepCoral, 8),
  ],
  TurtleItem.bowTie: [
    const _Shape(
      'M 74 696 C 110 746 180 766 262 760 C 350 754 420 716 468 652',
      _deepBlue,
      22,
    ),
    const _Shape(
      'M 226 766 C 190 738 150 716 126 716 C 108 718 102 808 120 826 '
      'C 144 832 194 808 226 784 C 262 808 312 830 334 822 '
      'C 350 800 344 716 326 712 C 302 712 260 740 226 766 Z',
      _blue,
    ),
    for (final (x, y, radius) in const [
      (146.0, 750.0, 10.0),
      (142.0, 796.0, 10.0),
      (182.0, 774.0, 9.0),
      (306.0, 746.0, 10.0),
      (312.0, 792.0, 10.0),
      (270.0, 772.0, 9.0),
    ])
      _Shape(_dot(x, y, radius), _cream),
    const _Shape(
      'M 206 746 C 218 740 236 740 248 746 C 254 762 254 786 248 800 '
      'C 236 806 218 806 206 800 C 200 786 200 762 206 746 Z',
      _deepBlue,
    ),
  ],
  TurtleItem.flowerShell: [
    for (final (index, (x, y, scale)) in _plates.indexed)
      ..._flower(
        x,
        y,
        scale,
        const [_pink, _cream, _pink, _cream, _cream][index],
      ),
  ],
  TurtleItem.starShell: [
    for (final (x, y, scale) in _plates)
      _Shape(_place(_star, x, y, scale), _yellow),
  ],
  TurtleItem.stripedShell: [
    for (final (index, y) in const [
      150.0,
      250.0,
      350.0,
      450.0,
      550.0,
      650.0,
    ].indexed)
      _Shape(
        'M 240 ${y + 90} C 420 ${y - 20} 720 ${y - 20} 940 ${y + 150} '
        'L 940 ${y + 254} C 720 ${y + 84} 420 ${y + 84} 240 ${y + 194} Z',
        index.isEven ? _coral : _yellow,
      ),
  ],
  TurtleItem.heartShell: [
    for (final (index, (x, y, scale)) in _plates.indexed)
      _Shape(_place(_heart, x, y, scale), index.isEven ? _pink : _coral),
  ],
};
