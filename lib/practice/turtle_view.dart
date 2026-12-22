import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// What the turtle is doing.
enum TurtleMood { resting, happy, thinking, pointing, waving, asleep }

/// The turtle that keeps someone company while practicing.
///
/// It is one animation by Google's Noto artists (CC BY 4.0). Every mood plays a
/// part of it, and then holds still for a while: nothing moves in a way the
/// artists didn't make. Other art only needs changes in this file.
class TurtleView extends StatefulWidget {
  final TurtleMood mood;
  final double size;

  /// Whether it looks to the left instead of the right.
  final bool facesLeft;

  /// Whether it may move. It also keeps still if the device asks for that.
  final bool moves;

  const TurtleView({
    super.key,
    this.mood = TurtleMood.resting,
    this.size = 160,
    this.facesLeft = false,
    this.moves = true,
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
  static const _closeEyes = (from: 44, to: 51);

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

  bool get _mayMove => widget.moves && !MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_moved != _mayMove) _show();
  }

  @override
  void didUpdateWidget(TurtleView old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood || _moved != _mayMove) _show();
  }

  @override
  void dispose() {
    _turn++;
    _pause?.cancel();
    _position.dispose();
    super.dispose();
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
        TurtleMood.asleep => _closeEyes.to,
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
      case TurtleMood.asleep:
        await play(_closeEyes);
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
          flipX: !widget.facesLeft,
          child: Lottie.asset(
            'assets/turtle/turtle.json',
            controller: _position,
            options: LottieOptions(enableMergePaths: true),
            errorBuilder: (_, _, _) => const SizedBox(),
          ),
        ),
      ),
    );
  }
}
