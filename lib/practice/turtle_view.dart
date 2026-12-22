import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import 'practice_rewards.dart';
import 'turtle_outfit.dart';

/// What the turtle is doing.
enum TurtleMood { resting, happy, thinking, pointing, waving }

/// The turtle that keeps someone company while practicing.
///
/// It is one animation by Google's Noto artists (CC BY 4.0). Every mood plays a
/// part of it, and then holds still for a while: nothing moves in a way the
/// artists didn't make. Other art only needs changes in this file.
class TurtleView extends StatefulWidget {
  final TurtleMood mood;
  final double size;

  /// Whether it may move. It also keeps still if the device asks for that.
  final bool moves;

  /// Its clothes, one for each spot.
  final Set<TurtleItem> wearing;

  const TurtleView({
    super.key,
    this.mood = TurtleMood.resting,
    this.size = 160,
    this.moves = true,
    this.wearing = const {},
  });

  @override
  State<TurtleView> createState() => _TurtleViewState();
}

/// A part of the animation, in frames.
typedef _Part = ({int from, int to});

class _TurtleViewState extends State<TurtleView>
    with SingleTickerProviderStateMixin {
  static const _frames = 204;
  static const _framesPerSecond = 60;

  /// Smiling, with its feet on the ground.
  static const _rest = 200;
  static const _lookAround = (from: 0, to: 95);
  static const _jump = (from: 97, to: _rest);
  static const _lookUp = (from: 6, to: 32);
  static const _lookAhead = (from: 50, to: 66);

  /// Back from a held look. Both end where the resting pose fits.
  static const _afterLookUp = (from: 36, to: 50);
  static const _afterLookAhead = (from: 70, to: 90);

  static const _betweenLooks = Duration(seconds: 5);

  /// It doesn't smile while looking at something, so not for long.
  static const _longestLook = Duration(milliseconds: 1300);

  late final AnimationController _position = AnimationController(
    vsync: this,
    value: _rest / _frames,
  );
  Timer? _pause;

  /// How to get back from the look it is holding, if any.
  _Part? _wayBack;

  /// Grows with every new mood, so that older ones stop.
  int _turn = 0;
  bool? _moved;

  /// Keeps its old clothes on until the new ones are ready.
  LottieComposition? _turtle;

  /// A copy, as the set it was given may be changed later.
  var _wearing = const <TurtleItem>{};

  bool get _mayMove => widget.moves && !MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _dress();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_moved != _mayMove) _show();
  }

  @override
  void didUpdateWidget(TurtleView old) {
    super.didUpdateWidget(old);
    if (!setEquals(_wearing, widget.wearing)) _dress();
    if (old.mood != widget.mood || _moved != _mayMove) _show();
  }

  @override
  void dispose() {
    _turn++;
    _pause?.cancel();
    _position.dispose();
    super.dispose();
  }

  Future<void> _dress() async {
    final wearing = _wearing = {...widget.wearing};
    final ready = loadedTurtle(wearing);
    if (ready != null) {
      _turtle = ready;
      return;
    }
    LottieComposition? turtle;
    try {
      turtle = await loadTurtle(wearing);
    } catch (_) {
      // Practice works without the turtle, so nothing is shown instead.
    }
    if (mounted && identical(wearing, _wearing)) {
      setState(() => _turtle = turtle);
    }
  }

  Future<void> _show() async {
    final turn = ++_turn;
    _pause?.cancel();
    _position.stop();
    _moved = _mayMove;
    final wayBack = _wayBack;
    _wayBack = null;
    if (!_mayMove) {
      _hold(switch (widget.mood) {
        TurtleMood.resting => _rest,
        TurtleMood.happy || TurtleMood.waving => 126,
        TurtleMood.thinking => _lookUp.to,
        TurtleMood.pointing => _lookAhead.to,
      });
      return;
    }
    Future<void> play(_Part part) async {
      if (turn != _turn) return;
      _hold(part.from);
      await _position.animateTo(
        part.to / _frames,
        duration: Duration(
          milliseconds: (part.to - part.from) * 1000 ~/ _framesPerSecond,
        ),
      );
    }

    Future<void> look(_Part there, _Part back) async {
      await play(there);
      if (turn != _turn) return;
      _wayBack = back;
      _pause = Timer(_longestLook, () async {
        _wayBack = null;
        await play(back);
        _restFrom(turn);
      });
    }

    if (wayBack != null) await play(wayBack);
    switch (widget.mood) {
      case TurtleMood.thinking:
        await look(_lookUp, _afterLookUp);
      case TurtleMood.pointing:
        await look(_lookAhead, _afterLookAhead);
      case TurtleMood.happy || TurtleMood.waving:
        await play(_jump);
        _restFrom(turn);
      case TurtleMood.resting:
        _restFrom(turn);
    }
  }

  /// Stands still, and has a look around now and then.
  void _restFrom(int turn) {
    if (turn != _turn) return;
    _hold(_rest);
    _pause = Timer(_betweenLooks, () async {
      _hold(_lookAround.from);
      await _position.animateTo(
        _lookAround.to / _frames,
        duration: const Duration(milliseconds: 95 * 1000 ~/ _framesPerSecond),
      );
      _restFrom(turn);
    });
  }

  void _hold(int frame) => _position.value = frame / _frames;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: widget.size,
        child: Transform.flip(
          // The artists drew it looking to the left.
          flipX: true,
          child: _turtle == null
              ? null
              : Lottie(
                  composition: _turtle,
                  controller: _position,
                  options: LottieOptions(enableMergePaths: true),
                ),
        ),
      ),
    );
  }
}
