import 'package:flutter/material.dart';

import '../models/aac_models.dart';
import 'aac_grid_button.dart';

/// A copy of a tapped button that shrinks and fades on its way to the message.
class FlyingTile extends StatefulWidget {
  final AACButton button;
  final Rect start;
  final Offset target;
  final VoidCallback onComplete;

  const FlyingTile({
    super.key,
    required this.button,
    required this.start,
    required this.target,
    required this.onComplete,
  });

  @override
  State<FlyingTile> createState() => _FlyingTileState();
}

class _FlyingTileState extends State<FlyingTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  late final Animation<Offset> _position = Tween(
    begin: widget.start.topLeft,
    end: widget.target,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic));
  late final Animation<double> _opacity = Tween(begin: 1.0, end: 0.0).animate(
    CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.4, 1.0, curve: Curves.easeIn),
    ),
  );
  late final Animation<double> _scale = Tween(
    begin: 1.0,
    end: 0.42,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

  @override
  void initState() {
    super.initState();
    _controller.forward().then((_) => widget.onComplete());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Only decoration: it must never catch a tap meant for the board.
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => Stack(
            children: [
              Positioned.fromRect(
                rect: _position.value & widget.start.size,
                child: FadeTransition(
                  opacity: _opacity,
                  child: ScaleTransition(scale: _scale, child: child),
                ),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: AACTile(widget.button),
          ),
        ),
      ),
    );
  }
}
