import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'localized.dart';

/// Draws attention to the button to press next: a thick ring that pulses a few
/// times and then stays.
class Highlight extends StatefulWidget {
  final bool on;
  final Widget child;

  const Highlight({super.key, required this.on, required this.child});

  @override
  State<Highlight> createState() => _HighlightState();
}

class _HighlightState extends State<Highlight>
    with SingleTickerProviderStateMixin {
  static const _pulses = 4;

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100 * _pulses),
  );

  @override
  void initState() {
    super.initState();
    if (widget.on) {
      _pulse.forward();
      _bringIntoView();
    }
  }

  /// On small screens the board scrolls, and the button could be out of sight.
  void _bringIntoView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || Scrollable.maybeOf(context) == null) return;
      Scrollable.ensureVisible(
        context,
        alignment: 0.5,
        duration: const Duration(milliseconds: 250),
      );
    });
  }

  @override
  void didUpdateWidget(Highlight old) {
    super.didUpdateWidget(old);
    if (widget.on == old.on) return;
    if (widget.on) {
      _pulse.forward(from: 0);
      _bringIntoView();
    } else {
      _pulse.reset();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.on) return widget.child;
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      hint: context.l10n.pressNext,
      child: Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          widget.child,
          // Mostly outside the button, so it doesn't cover the word.
          Positioned(
            left: -4,
            top: -4,
            right: -4,
            bottom: -4,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (_, _) {
                  final phase = (_pulse.value * _pulses * 2) % 2;
                  final wave = still || _pulse.isCompleted
                      ? 1.0
                      : 1 - (phase - 1).abs();
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.highlight,
                        width: 4 + 2 * wave,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
