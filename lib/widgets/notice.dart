import 'dart:async';

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Shows short notices over its child without ever blocking it: taps go
/// straight through to the buttons underneath.
class NoticeArea extends StatefulWidget {
  final Widget child;

  const NoticeArea({super.key, required this.child});

  @override
  State<NoticeArea> createState() => NoticeAreaState();
}

class NoticeAreaState extends State<NoticeArea> {
  static const _duration = Duration(seconds: 6);

  String? _text;
  Timer? _timer;

  void show(String text) {
    _timer?.cancel();
    _timer = Timer(_duration, () => setState(() => _text = null));
    setState(() => _text = text);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _text;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (text != null)
          IgnorePointer(
            child: Align(
              alignment: Alignment.topCenter,
              child: Semantics(
                liveRegion: true,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 620),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.paper,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.frame, width: 2),
                    boxShadow: const [
                      BoxShadow(color: Colors.black45, blurRadius: 10),
                    ],
                  ),
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: AppColors.text),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
